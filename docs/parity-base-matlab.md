# MATLAB R2026a 基础函数清单 × TensorLab 对齐比较表

> 交付物：`ml-func-inventory-01`（只出表，不实现）。生成时间：2026-11-15 15:32:51。
> MATLAB：`26.1.0.3203278 (R2026a)`；TensorLab：`0.3.0`（内核 RunMat `0.6.2`，兼容目标 R2026a）。（该值为 0.3.0 时点；2026-12-03 裁决 B 后当前版本为 `0.7.0`，本行不改动以保对拍可追溯）
> 数据来源全部为**本机实测**：MATLAB 侧 `matlab -batch` 枚举 + TensorLab 预编译二进制 `tensorlab.exe run` 探针，未使用任何记忆中的函数清单。
> 2026-11-22 回写：v0.7 基础对齐批次新增 m 实现 elfun 26 / specfun 15 / elmat 12（状态 `toolbox-m`），§二/§三 统计已同步；逐函数验收见 `RUN_REPORT.md`。

---

## 一、方法与口径

### 1.1 范围

只收录**基础 MATLAB（Base MATLAB）**：`matlabroot/toolbox/matlab/**` 下的 `.m` 文件 + 该子树的 MATLAB 内置函数（builtin，无源文件）。
工具箱专属函数（Signal Processing / Image Processing / Statistics / Optimization / Control / Deep Learning …）**不进表**；同名撞车时以「解析路径是否落在 `toolbox/matlab` 内」判定（`which()` 实测）。

### 1.2 MATLAB 侧：文件枚举（1 次 `matlab -batch`）

```matlab
root = fullfile(matlabroot, 'toolbox', 'matlab');
d = dir(fullfile(root, '**', '*.m'));            % 14234 个 dir 条目
% 排除：Contents.m；路径段 private / examples / helptools；以 @ 或 + 开头的目录（类方法 / 包函数）
% 保留：文件名去扩展名（函数名），并记录相对 toolbox/matlab 的首层子目录作为「分类」
```

| 步骤 | 数量 |
|---|---:|
| `dir(**)` 条目 | 14234 |
| 排除后 `.m` 行 | 1717 |
| 去重后函数名 | 1710 |

（去重差 7 个：同名文件分布在多个子目录，例如 `demos/` 与 `graphics/` 下重复的示例函数。）

### 1.3 MATLAB 侧：内置函数枚举（`help/matlab` 文档 TOC，1 次 `-batch`）

本机未安装 `help/…/ref` 参考页目录树（`REF_DIR_EXISTS=0`，另一路探针实测过），因此内置函数改用**安装自带的本地文档索引**
`matlabroot/help/matlab/helpfuncbycat.xml`（MATLAB 自己的函数目录 TOC，`<name>` 标签逐条列出函数名），再用运行时 `which`/`exist` 复核：

```matlab
xml   = fileread(fullfile(matlabroot,'help','matlab','helpfuncbycat.xml'));
names = unique(regexp(xml, '<name>([^<]+)</name>', 'tokens'));   % 3098 个名字
% 先剔除 obj.method 形式的命名空间/方法页（668 条），只留裸标识符 2430 条
for each n: e = exist(n); b = exist(n,'builtin'); w = which(n);  % 复核可解析性与归属
```

过滤规则（逐条给出被丢弃数量）：

| 过滤 | 数量 | 说明 |
|---|---:|---|
| 与文件枚举重名 | 1274 | 已在 1.2 收录，不重复计入 |
| runtime-missing/exist=0 | 622 | 文档页存在但运行时 `exist=0`（类页面/已移除/概念页），不是可调用函数 |
| outside-toolbox-matlab | 35 | 解析到 `toolbox/<其它工具箱>` → 工具箱函数被文档交叉引用，排除 |
| runtime-missing/exist=8 | 3 | `exist=8`（类） |
| class-method-or-package | 19 | `which` 落在 `@类/` 或 `+包/` 目录 → 类方法/包函数，不是可裸调用的基础函数 |
| runtime-missing/exist=1 | 1 | `exist=1`（变量/名字占位） |
| runtime-missing/exist=7 | 9 | `exist=7`（目录） |
| **文档 TOC 净增** | **467** | 429 个**内置函数**（`exist(n,'builtin')==5`，如 `abs` `acos` `all` `accumarray`，`which` 形如 `built-in (…/toolbox/matlab/elfun/abs)`）+ 38 个 `which` 指向排除目录（`helptools/`）或 p-code 的 `.m`（如 `close` `tiledlayout` `help` `web` `publish`），子目录一律取自 `which` 路径 |

**内置函数枚举的局限（必须明示）**：TOC 枚举到 554 个 `exist==5` 的内置函数；
**未被 MathWorks 文档收录的未文档化内置函数无法枚举**，本表对内置集合的覆盖是「文档完整、非穷尽」。
同样地，`toolbox/matlab` 下个别内部文件（回调、硬件支持包 shim、`actx*`）按本任务的目录口径计入，`未实现` 不代表业务缺口。

### 1.3b MATLAB 侧：核心类方法表补枚举（修掉 TOC 的整类漏项）

文档 TOC 只给「页面」，**算子函数没有独立 `<name>` 条目**（`minus` `times` `eq` `lt` `and` … 只出现在散文里），
因此第一轮枚举会整类漏掉它们。补一轮运行时枚举：26 个核心类的方法表 → `exist`/`which` 复核 → 用 **MATLAB 侧 0 参调用**判定「能否裸调用」：

```matlab
cls = {'double','single','int8',...,'logical','char','string','cell','struct','function_handle',
       'table','timetable','datetime','duration','calendarDuration','categorical','dictionary',
       'containers.Map','graph','digraph'};
names = unique([methods(cls{1}); methods(cls{2}); ...]);   % 352 个方法名
% 只保留 which 落在 toolbox/matlab 的候选（205 个，多为 @类/ 目录下的纯方法）
try, h = str2func(nm); h(); catch err, msg = err.message; end   % 报「未定义 / 输入参数不足」= 纯方法
```

| 步骤 | 数量 |
|---|---:|
| 核心类方法名（去重） | 352 |
| 其中位于 `@类/` `+包/`、可作为候选 | 205 |
| **0 参调用可通过（真·裸函数）** | **32** |
| 剔除 webscope/simulink 内部 `@` 目录胶水（`WSFlushStreamingClientQueues` 等 11 个）后净增 | **21** |

净增的 21 个含：`calendarDuration`、`categorical`、`codeIssues`、`datetime`、`digraph`、`eventtable`、`func2str`、`functions`、`graph`、`inline`、`polyshape`、`RandStream`、`serial`、`setmcrappkeys`、`string`、`struct2cell`、`table`、`timer`、`timeseries`、`timetable`、`tscollection`。
算子类 16 个（`and` `display` `eq` `ge` `gt` `ldivide` `le` `lt` `minus` `ne` `not` `or` `power` `rdivide` `sortrowsc` `times`）同样净增。
上一版口径（只看 TOC）会漏掉这一整类，实测 `minus(3,2)`/`eq(1,1)`/`times(2,3)` 在内核里都可用，故必须补。

### 1.4 TensorLab 侧：三路取数（全部可复现）

| 来源 | 命令 | 命中 |
|---|---|---:|
| 内核命令注册表 | `grep -n "fn name(&self) -> &'static str {" -A2 crates/tl-toolbox/src/lib.rs` | 6（`clear` `figures` `help` `mex` `vars` `version`） |
| 自写 m 函数 | `find toolbox -name '*.m' -not -path 'toolbox/+sic*' -not -path '*/private/*'` | 118 |
| 内核内置函数 | 预编译二进制探针（下表） | 见 §二 |

**关键口径修正（与规格字面不同，如实记录）**：规格 §2.2(1) 假设 m 语言内置函数都注册在 `crates/tl-toolbox/src/**` 的 `Command` 类型里。
实测**不是这样**：`crates/tl-toolbox/src/lib.rs` 的 `Command` 注册表只装 **宿主命令**（`help`/`vars`/`clear`/`figures`/`version`/`mex`，6 个，见 `help_overview()`），
m 语言内置函数（`sin`/`fft`/`plot` …）由**内核 RunMat 0.6.2** 提供（`crates/tl-kernel/Cargo.toml` 锁定 `runmat-builtins`/`runmat-runtime` 0.6.2），仓库里没有它们的源码。
因此「内核是否实现」改用**预编译二进制的黑盒探针**判定（规格 §4.2 允许并要求的等价方式），实现位置再反查内核宏注册表：`821` 个内核命中里 `758` 个能指到 `runmat-runtime-0.6.2` 的具体 `.rs`（如 `src/builtins/math/trigonometry/sin.rs`），其余 `63` 个标 `kernel::<name>` 并注明「注册宏未定位」。

```bash
# 内核宏注册名 → 源文件（在 cargo registry 的 runmat-runtime-0.6.2 目录内执行）
perl -0777 -ne 'while(/#\[(?:runmat_macros::)?runtime_builtin\((.*?)\)\]\s*\]/gs){$a=$1;
  while($a=~/\bname\s*=\s*"([A-Za-z0-9_]+)"/g){print "$1\t$ARGV\n"}}' $(find src/builtins -name "*.rs") | sort -u
```

### 1.5 探针方法与「已覆盖」判定

```matlab
% 每个名字：0 参调用，用错误消息区分「不存在」与「存在但参数不够」
try
  h = str2func(nm); h();
  fprintf('%s\tNOERROR\n', nm);            % 存在且 0 参可跑
catch err
  fprintf('%s\tCAUGHT\t%s\n', nm, err.message);  % "Undefined function: x" = 未实现；其它 = 已实现
end
```

- **已覆盖** = 消息**不以** `Undefined function:` 开头（"expected 1 args, got 0"、"not enough input arguments" 等都属于“函数存在”）。
- 规避副作用：`exit`/`quit`/`keyboard`/`input`/`pause`/`ui*`/`system`/`save`/`diary`/`delete` 等 89 个高危名字**单独分批**（每批 5 个、独立进程、150 s 超时）执行，其余 2088 个按 40/批执行，共 71 批；随后 3 轮补探：被 `clear`/关键字打断的 39 个、类方法表新增的 37 个、算子 16 个（逐名独立进程）。
- **实现位置列含义**：
  - `runmat-runtime-0.6.2:src/builtins/…::<name>`：内核宏注册位置。在 cargo registry 的 `runmat-runtime-0.6.2` 源码里 grep `#[runtime_builtin(name = "…")]` / `#[runmat_macros::runtime_builtin(...)]` 得到（`1082` 行 → `1057` 个唯一注册名）；仓库通过 `crates/tl-kernel/Cargo.toml` 锁定该依赖，TensorLab 不重写。
  - `kernel::<name>`：运行时命中但**注册宏未定位**（VM intrinsic / 常量 / 解析到安装目录同名 `.m`），不编造路径。
  - `crates/tl-toolbox/src/lib.rs::<name>`：TensorLab 宿主命令；`toolbox/…/<name>.m`：仓库自写 m 函数。
- 因为内核源码不在仓库内，**「内核命令」不满足「实现位置能指出仓库内文件」的严格形式**；这是本项目架构（薄封装 RunMat）的客观事实，不是取数缺失。§六给出复现探针，任何人可用同一二进制复验。

---

## 二、汇总统计

> **口径（2026-12-06 刷新，task-13）**：本节以 **§四 2214 行逐函数明细为唯一权威口径**，下方 §三/§四 与之同源。原 §二 聚合为 2026-11 时点旧快照，**已作废、不再使用**（如与本节或 §四 冲突，一律以 §四 为准）。

| 指标 | 数值 |
|---|---:|
| 基础函数总数（§四 明细行 / 去重唯一名） | **2214** / 2213（含 `addpath` 重名 2 行，见下数据缺陷） |
| 已覆盖（内核命令 + toolbox-m） | **1186** |
| **覆盖率** | **53.6%** |
| 未实现 | **1028** |

| 状态 | 数量 | 占总数 |
|---|---:|---:|
| 内核命令 | 872 | 39.4% |
| toolbox-m | 314 | 14.2% |
| 两者都有 | 0 | 0.0% |
| 未实现 | 1028 | 46.4% |

覆盖来源拆分：内核提供 **872** 个，`toolbox/**` 自写 m 函数覆盖 **314** 个（0 个两边都有）；逐函数状态见 §四，领域工具箱函数见 `docs/toolboxes/*.md`。

**数据缺陷与处理（登记，不改 §四）**：§四 明细有 2 处瑕疵——① `addpath` 重名 2 行（一行「内核命令」、一行「未实现」），同一函数被**双计**；② `addPath`（大写 P）实为 `addpath` 的大小写变体（MATLAB 大小写不敏感），却单列为「未实现」。按「**不改 §四**」边界，二者原样保留在 §四，故 §二/§三 聚合仍以 §四 **2214 行**口径为准（1186/1028/53.6%，与 §四完全一致）。据此**去重后唯一函数名 = 2213**（2214 − 1 重复行）；语义清理（删除重复的 `addpath` 未实现行、`addPath` 并入 `addpath`）后未实现可降至约 1026–1027，**留待 §四 owner 解冻后处理**。
> **【K82 订正 2026-12-11 platform-eng】** 上句括号里的依据「MATLAB 大小写不敏感」**作废**：R2026a 语言层**完全大小写敏感**（12 名实测：`SIN`/`Sin` 均报 `MATLAB:UndefinedFunction`；正交 `exist('sin')=5 / 'SIN'=0`）。本条**结论不变**（`addPath` 仍按小写化记账口径与 `addpath` 合并、未实现 1027），但**依据改为「记账口径去重」，不是「MATLAB 语义如此」**。旧句原样保留，订正见 `docs/gaps.md` K82。

### 2.1 2026-12-08 刷新（重探 1028 条「未实现」，TL-PARITY-DOC-REFRESH）

> **触发**：用户裁决 4「parity-base-matlab.md 中还有多少个没有实现？更新文档」。
> **被测物（三元组，本轮实测）**：`target\artifacts\tensorlab-verbatim-016b163e-20261208-065504.exe` = **180,771,328 B** / **`016B163ECC159932C4B66E5095B038C3C5513DCDAAF4E386D39564A7FED044FE`** / mtime **2026-12-08 06:47:39 +08:00**（冻结副本，与 `target\debug\tensorlab.exe` 逐字节相同）。**不用**现役 `target\debug` 路径：runtime 正在重建 exe，现役路径随时被覆盖。
> **探针口径（沿用 §1.5，不新造）**：每个名字 0 参调用（`str2func(nm)` 取句柄后调用）；消息以 `Undefined function:` 开头 ⇒ **仍未实现**，否则 ⇒ 函数存在。
> **范围（不重探全量）**：只重探 12-06 标为「未实现」的 **1028** 条 + 已覆盖列确定性系统抽样 **60** 条。**全量 2214 条没有重探 = 未验证**（不得据本轮结果推断未探过的那部分）。

**三数对账（合计必须等于 12-06 的 1028）**

| 项 | 数量 | 依据（逐条可核） |
|---|---:|---|
| 仍未实现 **X** | **1028** | 1027 条在仓库根 cwd 直接判定为 `Undefined function: <name>`；`license` 1 条在仓库根因 cwd 同名文件干扰（见下「盲区 2」），换无同名文件 cwd 复探亦为 `Undefined function: license` ⇒ 计入仍未实现 |
| 已转已覆盖 **Y** | **0** | 无一条由「未实现」转出（每一条消息都是 `Undefined function: <name>`，且消息内名字与被探名字逐条相同，自洽检查 0 例外） |
| 不可判 **Z** | **0** | 探针 1028 条记录全命中：0 条缺失（无进程被杀/崩溃/退出导致丢记录），0 条落在「不可判」消息形态 |

**1028 + 0 + 0 = 1028** ✅ 与 12-06 基线相等 ⇒ **本表「未实现」数本轮不变**。

**为什么 12-07～12-08 那批修复没让这个数下降（如实登记，不含推断）**：那批被修的函数（`ga` / `particleswarm` / `patternsearch` / `simulannealbnd` / `stft` / `istft` / `pspectrum` / `allmargin` / `kalman` / `d2c` / `kaiserord` / `imnoise` …）**在本表里根本没有行**——本表只收 `help/matlab` 文档 TOC 的 MATLAB 基础函数，上述函数属领域工具箱，登记在 `docs/toolboxes/*.md`。本表里与它们沾边的只有 3 个名字：`convn`（datafun / toolbox-m）、`optimget`（optimfun / toolbox-m）、`maxNumCompThreads`（elmat / toolbox-m），12-06 就已是「已覆盖」，本来就不在 1028 里。本表是**函数名存在性普查**，不因行为修复而升降。

**已覆盖列回归抽检（60 条，单列，不并入分母）**：**59/60** 与 12-06 一致（仍判「存在」）；1 条 `Inf` 判成 `Undefined function: Inf` —— 属探针规则盲区（见下），**不是**实现回落。

**本轮新登记的两条探针规则盲区（不改 §1.5 正文，也**不改 §四 任何数据行**；留待 §四 owner 解冻后处理）**

**盲区 A · 规则盲区·非缺口：常量型内置不可当句柄调用**（`probes/S2.m`，raw `S2.TL.out.bin`，cwd=干净 sandbox）

下列 **6 个名字**（本轮逐个实测）：

| 名字 | 0 参句柄调用 | 作为值 | §四 现状态 |
|---|---|---|---|
| `pi` | `Undefined function: pi` | `3.141593` | 已覆盖（数据行未改） |
| `eps` | `Undefined function: eps` | `2.220e-16` | 已覆盖（数据行未改） |
| `NaN` | `Undefined function: NaN` | `isnan(NaN)`=1 | 已覆盖（数据行未改） |
| `Inf` | `Undefined function: Inf` | `Inf`；`ones(2,2)*Inf` 尺寸 2×2 且 `isinf`=1 | 已覆盖（§四 当前 :839，`kernel::Inf`；数据行未改） |
| `i` | `Undefined function: i` | `abs(i*i+1)<1e-12`=1 | 已覆盖（数据行未改） |
| `j` | `Undefined function: j` | 同 `i` 语义 | 已覆盖（数据行未改） |

⇒ 按 §1.5 字面规则这 6 个名字会被假报成「未实现」，但它们**不是缺口**，属**探针规则盲区**（对照：`nan` `inf` `true` `false` 可 0 参调用，NOERROR）。
**处置：仅登记，不动数据。**这 6 行的状态/sha 一律保持 12-06 原样，`1186 / 1028` 的账不受影响；要改口径必须等 §四 owner 解冻后统一处理，**不得由本次刷新顺手改**。

**盲区 B · cwd 同名文件会让规则假报「已覆盖」**（`probes/S1.m` 跑两次，raw `S1_repo.TL.out.bin` / `S1_sandbox.TL.out.bin`）

| cwd | `license` 的 0 参结果 |
|---|---|
| 仓库根 `F:\软件开发\TensorLab`（根下有 `LICENSE` 文本文件） | `Could not parse function source '…\TensorLab\license': Syntax error at position 157: Unexpected adjacency … (found: 'documentation')` |
| 无同名文件的 `docs\review\2026-12-08-parity-refresh\sandbox` | **`Undefined function: license`** |

⇒ 仓库根那条消息是 **Windows 大小写不敏感下名称解析命中了根目录 `LICENSE` 文本文件、再按 m 源码解析失败**，**不是实现证据**；`license` 实为**仍未实现**。
这条的价值在于：它证明 §1.5 的「**非 `Undefined function:` 即已覆盖**」**在 cwd 存在同名文件时会假报已覆盖**。⇒ 今后任何普查口径必须是「**干净 cwd + 非 `Undefined function:` 消息逐条人审**」，不能只看消息前缀。

**附：2214 与 2213 的差 1 —— 口径分离后两边都成立（含我上一轮的错，原样登记）**

**先认错**：我上一轮写「`addpath` / `addPath` 两行大小写不同，**不是同一函数名双计**，『2213』的推导前提不成立」——**这句错在没带口径**。MATLAB 函数名**大小写不敏感**，`addPath` 与 `addpath` 就是**同一个函数**，所以文档记的 **2213 在 MATLAB 语义口径下是对的**。我那句话只在「字符串大小写敏感」口径下成立（2214 行确实无精确重名）。**两句话各自都对，但我没带口径就下结论，是错的。**（这是本文件最该留下的自省：口径不写清，正确的观察也会得出错误的结论。）
> **【K82 订正 2026-12-11 platform-eng】** 本句**实测为假**：MATLAB R2026a 语言层**完全大小写敏感**，「MATLAB 能跑、TL 报错」点数 = **0/30**（`docs/review/2026-12-10-case-insensitive-name/CASE-SENSITIVITY-R1.md`）。**上一轮为什么会错**：把「Windows 文件名不区分大小写」外推成「MATLAB 函数名不敏感」，从未实测 —— 那是推断，不是观测。`addPath` 与 `addpath` 在**记账口径**上按小写合并仍成立（2213 不必改），但**不能**写成「MATLAB 语义上是同一函数」。旧句原样保留。

**全表实测（`tools/analysis/parity_case_dedup.cjs` → `docs/review/2026-12-08-parity-refresh/case-dedup.json`）**：精确（大小写敏感）重名 **0**；小写后同名组**全表只有 1 组**（`addpath` ↔ `addPath`）；`diff_rows = 1`。

**那个差 1 就是这一行**（现 :1005，原文五列）：

| MATLAB 函数 | 分类 | TensorLab 状态 | 实现位置 | 备注 |
|---|---|---|---|---|
| `addPath` | general | 未实现 | — | RunMat 大小写敏感：`addpath`（小写）已实现并注册，`addPath` 未注册（MATLAB 侧大小写不敏感） |
> **【K82 订正 2026-12-11 platform-eng】** 上表 `addPath` 行备注里的「MATLAB 侧大小写不敏感」**作废**（R2026a 完全大小写敏感，实测 0/30）；该备注只保留前半句「RunMat 大小写敏感：`addpath` 已实现、`addPath` 未注册」。旧句原样保留，订正见 K82。

（对照行 :1004：`| \`addpath\` | general | 内核命令 | \`runmat-runtime-0.6.2:src/builtins/io/repl_fs/addpath.rs::addpath\` |  |`）

**三数并列，各自带口径，谁也不占唯一真值**：

| 口径 | 函数名数 | 未实现数 | 依据 |
|---|---:|---:|---|
| **§四 行口径**（大小写敏感的字符串记账） | **2214** | **1028** | 本轮实测：1028 条逐条重探全部仍报 `Undefined function:`（§2.1 三数对账）；无精确重名 |
| **MATLAB 语义口径**（函数名大小写不敏感，`addPath` ≡ `addpath`） | **2213** | **1027** | 1028 − `addPath` 1 行；本轮可复算，与 12-06 §二 的 2213 一致 |
| 12-06 §二 旧记「约 1026–1027」 | — | 约 1026–1027 | **1026 不成立**：它需要**两处**重复才能再减 1，实测全表只有 **1** 组（`addpath` ↔ `addPath`）⇒ 旧记下界作废，语义口径实测值就是 **1027** |
> **【K82 订正 2026-12-11 platform-eng】** 口径名里的「函数名大小写不敏感」**表述作废**（R2026a 完全大小写敏感）。该行数字 **2213 / 1027 保留**，但其性质应读作「**小写化去重的记账口径**」，不读作「MATLAB 语义事实」。旧句原样保留。

**`addPath` 这行必须留，不许删——它是实测出来的真实缺口，不是记账失误**（`probes/S3.m`，raw `S3.TL.out.bin`，cwd=干净 sandbox）：

| 0 参调用 | 实测消息 | 含义 |
|---|---|---|
| `addpath` | `at least one folder must be specified` | 函数**存在**（已覆盖） |
| `addPath` | `Undefined function: addPath` | 大写 P 调不到 |
| `ADDPATH` | `Undefined function: ADDPATH` | 全大写也调不到 ⇒ **TensorLab 名字解析完全大小写敏感** |

⇒ 这是**实现侧大小写敏感导致的真实兼容性缺口**：MATLAB 里 `addPath`/`ADDPATH` 都能跑，TL 里直接 `Undefined function`。因此两种用法并存，不要合并成一件事：
- 当「**函数存在性**」表用（本表 §二/§三/§四 的口径）→ `addPath` 与 `addpath` 是同一函数，未实现按 **1027**；
- 当「**TL vs MATLAB 行为差异**」清单用 → `addPath` 这一行**必须在**，它记录的是一个面向所有用户的大小写兼容性缺口（不只 `addPath`：`SIN(1)`/`Plot(x,y)`/`ZEROS(3)` 在 MATLAB 能跑、在 TL 会 `Undefined function`；该影响面已由 Leader 另开单 `TL-L5-CASE-INSENSITIVE-NAME-RESOLUTION` 归 runtime 取证，**本表不做实现改动**）。
- 本轮**未改 §四 任何数据行**：`addPath` 仍记「未实现」、`addpath` 仍记「内核命令」，`1186 / 1028` 的账保持不变；是否改为「兼容性缺口」注记需 §四 owner 解冻后统一处理。
> **【K82 订正 2026-12-11 platform-eng】** 本节两处**实测为假**：① `:230`「MATLAB 里 `addPath`/`ADDPATH` 都能跑」—— 两者**未单独实测**，按同族实测（非小写调用一律 `MATLAB:UndefinedFunction`）该句只能算**未验证**，不得当事实引用；② `:232`「`SIN(1)`/`Plot(x,y)`/`ZEROS(3)` 在 MATLAB 能跑」—— `SIN`/`PLOT` 在 MATLAB **同样报 `MATLAB:UndefinedFunction`**，而 `ZEROS` 在 **TL 反而能跑**（TL 的 6 名豁免之一），方向与原文相反；「MATLAB 能跑、TL 报错」= **0/30**。**上一轮为什么会错**：把 Windows 文件系统的大小写不敏感当成 MATLAB 语言层规则，未实测。旧句原样保留，订正见 K82。

**本轮证据落点**：`docs/review/2026-12-08-parity-refresh/`（`probes/` 探针 .m、`raw/` 原始字节 + 每批 sha、`analysis-unimpl.json` / `analysis-spot.json` / `crosscheck.json` / `section23-check.json`），报告 `docs/review/2026-12-08-parity-refresh.md`。

---

## 三、按子目录覆盖表

`toolbox/matlab` 首层子目录（内置函数取 `which` 的 `built-in (…/toolbox/matlab/<子目录>/<name>)` 中的子目录）；本节数值按 §四 明细重算（2026-12-06）：「函数数」合计 2214，「已覆盖」= 内核命令 + toolbox-m，「未实现」= 探针报 `Undefined function`。

| 子目录 | 函数数 | 已覆盖 | 未实现 | 覆盖率 | 内核 | toolbox-m |
|---|---:|---:|---:|---:|---:|---:|
| `graphics` | 457 | 133 | 324 | 29.1% | 127 | 6 |
| `datatypes` | 118 | 91 | 27 | 77.1% | 80 | 11 |
| `uitools` | 111 | 6 | 105 | 5.4% | 6 | 0 |
| `strfun` | 108 | 90 | 18 | 83.3% | 76 | 14 |
| `datafun` | 102 | 98 | 4 | 96.1% | 71 | 27 |
| `io` | 89 | 69 | 20 | 77.5% | 63 | 6 |
| `elmat` | 83 | 83 | 0 | 100.0% | 65 | 18 |
| `demos` | 76 | 0 | 76 | 0.0% | 0 | 0 |
| `elfun` | 72 | 72 | 0 | 100.0% | 46 | 26 |
| `lang` | 70 | 39 | 31 | 55.7% | 32 | 7 |
| `matfun` | 63 | 63 | 0 | 100.0% | 26 | 37 |
| `general` | 62 | 26 | 36 | 41.9% | 23 | 3 |
| `codetools` | 61 | 10 | 51 | 16.4% | 10 | 0 |
| `ops` | 60 | 60 | 0 | 100.0% | 47 | 13 |
| `funfun` | 55 | 39 | 16 | 70.9% | 21 | 18 |
| `sparfun` | 50 | 50 | 0 | 100.0% | 12 | 38 |
| `polyfun` | 46 | 32 | 14 | 69.6% | 11 | 21 |
| `matlab_sci` | 43 | 22 | 21 | 51.2% | 21 | 1 |
| `specfun` | 41 | 41 | 0 | 100.0% | 15 | 26 |
| `timefun` | 32 | 32 | 0 | 100.0% | 21 | 11 |
| `timeseries` | 30 | 0 | 30 | 0.0% | 0 | 0 |
| `mathvalidator` | 29 | 29 | 0 | 100.0% | 25 | 4 |
| `hardware` | 26 | 0 | 26 | 0.0% | 0 | 0 |
| `uicomponents` | 25 | 0 | 25 | 0.0% | 0 | 0 |
| `winfun` | 23 | 1 | 22 | 4.3% | 1 | 0 |
| `external` | 22 | 6 | 16 | 27.3% | 6 | 0 |
| `audiovideo` | 20 | 10 | 10 | 50.0% | 8 | 2 |
| `iofun` | 19 | 10 | 9 | 52.6% | 7 | 3 |
| `charts` | 18 | 2 | 16 | 11.1% | 2 | 0 |
| `helptools` | 16 | 1 | 15 | 6.3% | 1 | 0 |
| `oss` | 15 | 13 | 2 | 86.7% | 6 | 7 |
| `images` | 14 | 14 | 0 | 100.0% | 5 | 9 |
| `authnz` | 11 | 0 | 11 | 0.0% | 0 | 0 |
| `optimfun` | 9 | 6 | 3 | 66.7% | 3 | 3 |
| `(builtin-unnamed)` | 8 | 3 | 5 | 37.5% | 3 | 0 |
| `mpm` | 8 | 0 | 8 | 0.0% | 0 | 0 |
| `parallel` | 7 | 0 | 7 | 0.0% | 0 | 0 |
| `codeanalysis` | 6 | 0 | 6 | 0.0% | 0 | 0 |
| `configtools` | 6 | 4 | 2 | 66.7% | 3 | 1 |
| `guide` | 6 | 0 | 6 | 0.0% | 0 | 0 |
| `matlab_im` | 6 | 5 | 1 | 83.3% | 5 | 0 |
| `randfun` | 6 | 5 | 1 | 83.3% | 5 | 0 |
| `serial` | 5 | 0 | 5 | 0.0% | 0 | 0 |
| `testframework` | 5 | 3 | 2 | 60.0% | 3 | 0 |
| `validators` | 5 | 5 | 0 | 100.0% | 5 | 0 |
| `connector2` | 4 | 0 | 4 | 0.0% | 0 | 0 |
| `datamanager` | 4 | 0 | 4 | 0.0% | 0 | 0 |
| `images_nongraphics` | 4 | 2 | 2 | 50.0% | 1 | 1 |
| `networklib` | 4 | 1 | 3 | 25.0% | 1 | 0 |
| `serialport` | 4 | 0 | 4 | 0.0% | 0 | 0 |
| `appdesigner` | 3 | 0 | 3 | 0.0% | 0 | 0 |
| `git` | 3 | 0 | 3 | 0.0% | 0 | 0 |
| `indexing` | 3 | 2 | 1 | 66.7% | 1 | 1 |
| `mapreduceio` | 3 | 0 | 3 | 0.0% | 0 | 0 |
| `project` | 3 | 0 | 3 | 0.0% | 0 | 0 |
| `timerfun` | 3 | 3 | 0 | 100.0% | 3 | 0 |
| `xmlfun` | 3 | 2 | 1 | 66.7% | 2 | 0 |
| `bigdata` | 2 | 0 | 2 | 0.0% | 0 | 0 |
| `bluetooth` | 2 | 0 | 2 | 0.0% | 0 | 0 |
| `buildtool` | 2 | 0 | 2 | 0.0% | 0 | 0 |
| `graphfun` | 2 | 2 | 0 | 100.0% | 2 | 0 |
| `iot` | 2 | 0 | 2 | 0.0% | 0 | 0 |
| `apps` | 1 | 0 | 1 | 0.0% | 0 | 0 |
| `custom_package_repository_connection` | 1 | 0 | 1 | 0.0% | 0 | 0 |
| `datatools` | 1 | 0 | 1 | 0.0% | 0 | 0 |
| `dependency` | 1 | 0 | 1 | 0.0% | 0 | 0 |
| `filebrowser` | 1 | 0 | 1 | 0.0% | 0 | 0 |
| `filesystem` | 1 | 0 | 1 | 0.0% | 0 | 0 |
| `findfiles_ui` | 1 | 0 | 1 | 0.0% | 0 | 0 |
| `helptools_js` | 1 | 0 | 1 | 0.0% | 0 | 0 |
| `htmlviewer` | 1 | 0 | 1 | 0.0% | 0 | 0 |
| `imagesci_utils` | 1 | 0 | 1 | 0.0% | 0 | 0 |
| `indentcode` | 1 | 0 | 1 | 0.0% | 0 | 0 |
| `matlab_images` | 1 | 0 | 1 | 0.0% | 0 | 0 |
| `pathtool` | 1 | 0 | 1 | 0.0% | 0 | 0 |
| `remotearray` | 1 | 1 | 0 | 100.0% | 1 | 0 |
| `storage` | 1 | 0 | 1 | 0.0% | 0 | 0 |
| `system` | 1 | 0 | 1 | 0.0% | 0 | 0 |
| `taskpool` | 1 | 0 | 1 | 0.0% | 0 | 0 |
| `toolbox_packaging` | 1 | 0 | 1 | 0.0% | 0 | 0 |
| `uiscopes` | 1 | 0 | 1 | 0.0% | 0 | 0 |

### 3.1 2026-12-08 刷新后的分布（重算校验）

**结论：本节上表逐格不变。** 依据：本轮重探 §四 中 1028 条「未实现」，仍未实现 **1028** / 转已覆盖 **0** / 不可判 **0**（详见 §2.1），故未实现数与覆盖率（**53.6%**）均无变化，无需改格子。

重算校验（脚本 `tools/analysis/parity_consistent_sections.cjs`，只读）：§三 **81** 行合计 = 函数数 **2214** / 已覆盖 **1186** / 未实现 **1028** / 内核 **872** / toolbox-m **314**，与 §四 **2214** 行逐行聚合**零差异**（0 处不符、0 个 §四 子目录在 §三 缺失）。

未实现高度集中（前 5 个子目录合计 **592** 个，占未实现总数 **57.6%**）：`graphics` 324、`uitools` 105、`demos` 76、`codetools` 51、`general` 36。

未做：§五「未实现清单（Top 优先级建议）」**本轮未刷新**（仍为 12-06 内容）＝**未验证**，不得据本轮重探结果推断其优先级是否仍然成立。

---

## 四、逐函数比较表（2214 行）

按「分类」+ 函数名排序。`内核命令` = 内核 RunMat 提供；`toolbox-m` = 仓库 `toolbox/**` 自写 m 函数；`两者都有` = 上面两者；`未实现` = 探针报 `Undefined function`。

> **2026-12-08 刷新登记（TL-PARITY-DOC-REFRESH）**：本轮用冻结副本 `tensorlab-verbatim-016b163e-20261208-065504.exe`（180,771,328 B / `016B163E…D044FE`）重探本表 1028 条「未实现」，结果 **仍未实现 1028 / 转已覆盖 0 / 不可判 0**（三数对账 1028+0+0=1028）。因此**本表数据行本轮无状态改动**——不是跳过没做，而是重探结果就是「一条都没变」。逐条依据见 §2.1；`license`（`Could not parse function source`）与常量型内置（`pi`/`eps`/`NaN`/`Inf`/`i`/`j`）这两处探针规则盲区也登记在 §2.1，**不构成本表状态变化**。

| MATLAB 函数 | 分类（matlab 子目录） | TensorLab 状态 | 实现位置 | 备注 |
|---|---|---|---|---|
| `getenv` | (builtin-unnamed) | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/getenv.rs::getenv` | 内置函数，无源路径 |
| `innerNamespaces` | (builtin-unnamed) | 未实现 | — | 内置函数，无源路径 |
| `namespaceClasses` | (builtin-unnamed) | 未实现 | — | 内置函数，无源路径 |
| `namespaceFunctions` | (builtin-unnamed) | 未实现 | — | 内置函数，无源路径 |
| `pystringarray` | (builtin-unnamed) | 未实现 | — | 内置函数，无源路径 |
| `restFunctionServices` | (builtin-unnamed) | 未实现 | — | 内置函数，无源路径 |
| `string` | (builtin-unnamed) | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/core/string.rs::string` | 内置函数，无源路径 |
| `version` | (builtin-unnamed) | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/runtime_compat.rs::version` + `crates/tl-toolbox/src/lib.rs::version` | 内置函数，无源路径；TensorLab 宿主命令（非 m 内置） |
| `appdesigner` | appdesigner | 未实现 | — |  |
| `convertToGUIDECallbackArguments` | appdesigner | 未实现 | — |  |
| `mlappfinfo` | appdesigner | 未实现 | — |  |
| `mlappinstallfinfo` | apps | 未实现 | — |  |
| `audiodevinfo` | audiovideo | 未实现 | — |  |
| `audiodevreset` | audiovideo | 未实现 | — |  |
| `audioinfo` | audiovideo | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/audio/mod.rs::audioinfo` |  |
| `audioplayer` | audiovideo | 未实现 | — |  |
| `audioread` | audiovideo | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/audio/mod.rs::audioread` |  |
| `audiorecorder` | audiovideo | 未实现 | — |  |
| `audiouniquename` | audiovideo | 未实现 | — |  |
| `audiowrite` | audiovideo | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/audio/mod.rs::audiowrite` |  |
| `avgate` | audiovideo | 未实现 | — |  |
| `avifinfo` | audiovideo | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/avi.rs::avifinfo` |  |
| `aviinfo` | audiovideo | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/avi.rs::aviinfo` |  |
| `lin2mu` | audiovideo | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/audio/mod.rs::lin2mu` |  |
| `mmfileinfo` | audiovideo | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/audio/mod.rs::mmfileinfo` |  |
| `mu2lin` | audiovideo | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/audio/mod.rs::mu2lin` |  |
| `prefspanel` | audiovideo | 未实现 | — |  |
| `sonify` | audiovideo | 未实现 | — |  |
| `sound` | audiovideo | toolbox-m | `toolbox/audiovideo_sound/sound.m` | 无输出 no-op（本机无声卡时 R2026a 静默返回）；请求输出报 TooManyOutputs |
| `soundsc` | audiovideo | toolbox-m | `toolbox/audiovideo_soundsc/soundsc.m` | 无输出 no-op；请求输出报 TooManyOutputs |
| `VideoReader` | audiovideo | 未实现 | — |  |
| `VideoWriter` | audiovideo | 未实现 | — |  |
| `getSecret` | authnz | 未实现 | — |  |
| `getSecretMetadata` | authnz | 未实现 | — |  |
| `importSecrets` | authnz | 未实现 | — |  |
| `isSecret` | authnz | 未实现 | — |  |
| `listSecrets` | authnz | 未实现 | — |  |
| `removeSecret` | authnz | 未实现 | — |  |
| `removeSecretMetadata` | authnz | 未实现 | — |  |
| `renameSecret` | authnz | 未实现 | — |  |
| `secretID` | authnz | 未实现 | — |  |
| `setSecret` | authnz | 未实现 | — |  |
| `setSecretMetadata` | authnz | 未实现 | — |  |
| `istall` | bigdata | 未实现 | — |  |
| `tallrng` | bigdata | 未实现 | — |  |
| `bluetooth` | bluetooth | 未实现 | — |  |
| `bluetoothlist` | bluetooth | 未实现 | — |  |
| `buildplan` | buildtool | 未实现 | — |  |
| `buildtool` | buildtool | 未实现 | — |  |
| `ezcontour` | charts | 未实现 | — |  |
| `ezcontourf` | charts | 未实现 | — |  |
| `ezgraph3` | charts | 未实现 | — |  |
| `ezmesh` | charts | 未实现 | — |  |
| `ezmeshc` | charts | 未实现 | — |  |
| `ezplot` | charts | 未实现 | — |  |
| `ezplot3` | charts | 未实现 | — |  |
| `ezpolar` | charts | 未实现 | — |  |
| `ezsurf` | charts | 未实现 | — |  |
| `ezsurfc` | charts | 未实现 | — |  |
| `fcontour` | charts | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/fcontour.rs::fcontour` |  |
| `fimplicit` | charts | 未实现 | — |  |
| `fimplicit3` | charts | 未实现 | — |  |
| `fmesh` | charts | 未实现 | — |  |
| `fplot` | charts | 未实现 | — |  |
| `fplot3` | charts | 未实现 | — |  |
| `fpolarplot` | charts | 未实现 | — |  |
| `fsurf` | charts | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/fsurf.rs::fsurf` |  |
| `analyzeCodeCompatibility` | codeanalysis | 未实现 | — |  |
| `codeAnalyzer` | codeanalysis | 未实现 | — |  |
| `CodeCompatibilityAnalysis` | codeanalysis | 未实现 | — |  |
| `codeCompatibilityAnalyzer` | codeanalysis | 未实现 | — |  |
| `codeCompatibilityReport` | codeanalysis | 未实现 | — |  |
| `codeIssues` | codeanalysis | 未实现 | — |  |
| `arrayviewfunc` | codetools | 未实现 | — |  |
| `checkcode` | codetools | 未实现 | — |  |
| `code2html` | codetools | 未实现 | — |  |
| `codetoolsswitchyard` | codetools | 未实现 | — |  |
| `commandhistory` | codetools | 未实现 | — |  |
| `commandwindow` | codetools | 未实现 | — |  |
| `commonplotfunc` | codetools | 未实现 | — |  |
| `convertSpreadsheetDates` | codetools | 未实现 | — |  |
| `convertSpreadsheetExcelDates` | codetools | 未实现 | — |  |
| `DataTipUtilities` | codetools | 未实现 | — |  |
| `dbclear` | codetools | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/debugging.rs::dbclear` |  |
| `dbcont` | codetools | 未实现 | — |  |
| `dbdown` | codetools | 未实现 | — |  |
| `dbmex` | codetools | 未实现 | — |  |
| `dbquit` | codetools | 未实现 | — |  |
| `dbstack` | codetools | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/debugging.rs::dbstack` |  |
| `dbstatus` | codetools | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/debugging.rs::dbstatus` |  |
| `dbstep` | codetools | 未实现 | — |  |
| `dbstop` | codetools | 未实现 | — |  |
| `dbtype` | codetools | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/debugging.rs::dbtype` |  |
| `dbup` | codetools | 未实现 | — |  |
| `debug` | codetools | 未实现 | — |  |
| `edit` | codetools | 未实现 | — |  |
| `export` | codetools | 未实现 | — |  |
| `FilePathState` | codetools | 未实现 | — |  |
| `fixquote` | codetools | 未实现 | — |  |
| `functionhintsfunc` | codetools | 未实现 | — |  |
| `generateProfilerSelect` | codetools | 未实现 | — |  |
| `getcallinfo` | codetools | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/debugging.rs::getcallinfo` |  |
| `grabcode` | codetools | 未实现 | — |  |
| `imageview` | codetools | 未实现 | — |  |
| `initdesktoputils` | codetools | 未实现 | — |  |
| `m2struct` | codetools | 未实现 | — |  |
| `makemcode` | codetools | 未实现 | — |  |
| `mdbfileonpath` | codetools | 未实现 | — |  |
| `mdbpublish` | codetools | 未实现 | — |  |
| `mdbstatus` | codetools | 未实现 | — |  |
| `mlint` | codetools | 未实现 | — |  |
| `movieview` | codetools | 未实现 | — |  |
| `notebook` | codetools | 未实现 | — |  |
| `opentoline` | codetools | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/opentoline.rs::opentoline` |  |
| `openvar` | codetools | 未实现 | — |  |
| `plotpickerfunc` | codetools | 未实现 | — |  |
| `profile` | codetools | 内核命令 | `kernel::profile` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `profreport` | codetools | 未实现 | — |  |
| `profsave` | codetools | 未实现 | — |  |
| `profview` | codetools | 未实现 | — |  |
| `projdumpmat` | codetools | 未实现 | — |  |
| `publish` | codetools | 未实现 | — |  |
| `renameStructField` | codetools | 未实现 | — |  |
| `runreport` | codetools | 未实现 | — |  |
| `sharedplotfunc` | codetools | 未实现 | — |  |
| `snapnow` | codetools | 未实现 | — |  |
| `soundview` | codetools | 未实现 | — |  |
| `uiimport` | codetools | 未实现 | — |  |
| `urldecode` | codetools | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/http/compat.rs::urldecode` |  |
| `urlencode` | codetools | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/http/compat.rs::urlencode` |  |
| `validateFunctionSignaturesJSON` | codetools | 内核命令 | `kernel::validateFunctionSignaturesJSON` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `value2CustomFcn` | codetools | 未实现 | — |  |
| `workspace` | codetools | 未实现 | — |  |
| `workspacefunc` | codetools | 未实现 | — |  |
| `addpref` | configtools | toolbox-m | `toolbox/configtools_addpref/addpref.m` | 包装 ispref/setpref；已存在则报错 |
| `getpref` | configtools | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/compat.rs::getpref` |  |
| `ispref` | configtools | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/compat.rs::ispref` |  |
| `rmpref` | configtools | 未实现 | — |  |
| `setpref` | configtools | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/compat.rs::setpref` |  |
| `settings` | configtools | 未实现 | — |  |
| `codegen` | connector2 | 未实现 | — |  |
| `license` | connector2 | 未实现 | — | 探针在沙箱根目录把 `LICENSE` 当 m 文件解析（Windows 大小写不敏感）导致误判；在干净目录复测为 `Undefined function: license`，故改正为未实现 |
| `more` | connector2 | 未实现 | — |  |
| `ver` | connector2 | 未实现 | — |  |
| `addCustomPackageRepositoryConnection` | custom_package_repository_connection | 未实现 | — |  |
| `allbetween` | datafun | toolbox-m | `toolbox/ml_datafun_allbetween/allbetween.m` | 标量 logical 归约 |
| `bounds` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/reduction/bounds.rs::bounds` |  |
| `clip` | datafun | toolbox-m | `toolbox/ml_datafun_clip/clip.m` |  |
| `conv` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/signal/conv.rs::conv` |  |
| `conv2` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/signal/conv2.rs::conv2` |  |
| `convn` | datafun | toolbox-m | `toolbox/signal/convn.m` | 运行时命中来自安装目录 `toolbox/` 副本（`which` 解析到 `F:\软件开发\TensorLab\toolbox\…`），内核注册宏未定位 → 按仓库事实记 `toolbox-m` |
| `corrcoef` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/stats/summary/corrcoef.rs::corrcoef` |  |
| `cov` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/stats/summary/cov.rs::cov` |  |
| `cummax` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/reduction/cummax.rs::cummax` |  |
| `cummin` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/reduction/cummin.rs::cummin` |  |
| `cumprod` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/reduction/cumprod.rs::cumprod` |  |
| `cumsum` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/reduction/cumsum.rs::cumsum` |  |
| `cumtrapz` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/reduction/cumtrapz.rs::cumtrapz` |  |
| `deconv` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/signal/deconv.rs::deconv` |  |
| `del2` | datafun | toolbox-m | `toolbox/ml_datafun_del2/del2.m` | 内部点对齐，边界格式 gap |
| `detrend` | datafun | toolbox-m | `toolbox/ml_datafun_detrend/detrend.m` |  |
| `diff` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/reduction/diff.rs::diff` |  |
| `discretize` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/grouping.rs::discretize` |  |
| `fft` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/fft/forward.rs::fft` |  |
| `fft2` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/fft/fft2.rs::fft2` |  |
| `fftn` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/fft/fftn.rs::fftn` |  |
| `fftshift` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/fft/fftshift.rs::fftshift` |  |
| `fftw` | datafun | toolbox-m | `toolbox/datafun_fftw/fftw.m` | `fftw('planner')`→`'estimate'`；设置 planner 的返回值不比较；gap：规划器状态记忆、dwisdom/swisdom |
| `fillmissing` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/missing/mod.rs::fillmissing` |  |
| `fillmissing2` | datafun | toolbox-m | `toolbox/datafun_fillmissing2/fillmissing2.m` | 仅 `'linear'`（内部按 griddata 三角剖分，凸包外 NaN）；其余方法 gap |
| `filloutliers` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/stats/summary/outliers.rs::filloutliers` |  |
| `filter` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/signal/filter.rs::filter` |  |
| `filter2` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/image/filters/filter2.rs::filter2` |  |
| `findgroups` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/grouping.rs::findgroups` |  |
| `gradient` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/reduction/gradient.rs::gradient` |  |
| `groupcounts` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/grouping.rs::groupcounts` |  |
| `groupfilter` | datafun | 未实现 | — | 表分组过滤（table/timetable），C 类：表对象不在 m 层覆盖范围 |
| `groupsummary` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/analytics.rs::groupsummary` |  |
| `grouptransform` | datafun | 未实现 | — | 表分组变换（table/timetable），C 类：表对象不在 m 层覆盖范围 |
| `head` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/selectors.rs::head` |  |
| `histc` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/stats/hist/histc.rs::histc` |  |
| `histcounts` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/stats/hist/histcounts.rs::histcounts` |  |
| `histcounts2` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/stats/hist/histcounts2.rs::histcounts2` |  |
| `ifft` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/fft/ifft.rs::ifft` |  |
| `ifft2` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/fft/ifft2.rs::ifft2` |  |
| `ifftn` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/fft/ifftn.rs::ifftn` |  |
| `ifftshift` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/fft/ifftshift.rs::ifftshift` |  |
| `iqr` | datafun | toolbox-m | `toolbox/stats/iqr.m` | 运行时命中来自安装目录 `toolbox/` 副本（`which` 解析到 `F:\软件开发\TensorLab\toolbox\…`），内核注册宏未定位 → 按仓库事实记 `toolbox-m` |
| `isbetween` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/datetime/mod.rs::isbetween` |  |
| `ischange` | datafun | 未实现 | — | **阻塞（黑盒不可复现）**：R2026a 只支持 'mean'/'variance'/'linear'，但 TF 由内部自适应窗口 + 稳健标准化统计量决定；实测同一线性斜坡 1:10 在 3/5/7/9 点被判变（窗口截断效应），S1/S2 的“均值/斜率/方差/截距”语义也无法由公开行为稳定推出 → 按 clean-room 不复刻内部算法 |
| `islocalmax` | datafun | toolbox-m | `toolbox/ml_datafun_islocalmax/islocalmax.m` |  |
| `islocalmax2` | datafun | toolbox-m | `toolbox/ml_datafun_islocalmax2/islocalmax2.m` |  |
| `islocalmin` | datafun | toolbox-m | `toolbox/ml_datafun_islocalmin/islocalmin.m` |  |
| `islocalmin2` | datafun | toolbox-m | `toolbox/ml_datafun_islocalmin2/islocalmin2.m` |  |
| `ismissing` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/missing/mod.rs::ismissing` |  |
| `isoutlier` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/stats/summary/outliers.rs::isoutlier` |  |
| `issorted` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/sorting_sets/issorted.rs::issorted` |  |
| `issortedrows` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/sorting_sets/issortedrows.rs::issortedrows` |  |
| `isuniform` | datafun | toolbox-m | `toolbox/ml_datafun_isuniform/isuniform.m` |  |
| `kde` | datafun | toolbox-m | `toolbox/datafun_kde/kde.m` | 默认带宽 = 1.570383752·n^(-1/5)·MAD（黑盒拟合 R2026a）；核方差标准化（box ±√3 高 1/(2√3)、triangle ±√6、parabolic ±√5）；网格 [min−k·bw, max+k·bw] 100 点。gap：Support 非 unbounded、'plug-in' 带宽 |
| `mape` | datafun | toolbox-m | `toolbox/ml_datafun_mape/mape.m` |  |
| `max` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/reduction/max.rs::max` |  |
| `maxk` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/reduction/topk.rs::maxk` |  |
| `mean` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/reduction/mean.rs::mean` |  |
| `median` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/reduction/median.rs::median` |  |
| `min` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/reduction/min.rs::min` |  |
| `mink` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/reduction/topk.rs::mink` |  |
| `mode` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/stats/summary/mode.rs::mode` |  |
| `movmad` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/missing/mod.rs::movmad` |  |
| `movmax` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/reduction/moving.rs::movmax` |  |
| `movmean` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/reduction/moving.rs::movmean` |  |
| `movmedian` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/reduction/moving.rs::movmedian` |  |
| `movmin` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/reduction/moving.rs::movmin` |  |
| `movprod` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/reduction/moving.rs::movprod` |  |
| `movstd` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/reduction/moving.rs::movstd` |  |
| `movsum` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/reduction/moving.rs::movsum` |  |
| `movvar` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/reduction/moving.rs::movvar` |  |
| `normalize` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/stats/summary/normalize.rs::normalize` |  |
| `nufft` | datafun | toolbox-m | `toolbox/datafun_nufft/nufft.m` | 沿首个非单例维 `X(k)=ΣY.*exp(-2πi·T·f(k))`；默认 T=0:N-1、f=(0:N-1)/N；矩阵按列变换 |
| `nufftn` | datafun | toolbox-m | `toolbox/datafun_nufftn/nufftn.m` | N-D 可分离实现；默认每维 max(size(Y)) 点、f=(0:M-1)/M；输出列向量（第 1 维最快） |
| `pivot` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/analytics.rs::pivot` |  |
| `prctile` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/stats/summary/order_stats.rs::prctile` |  |
| `prod` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/reduction/prod.rs::prod` |  |
| `quantile` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/stats/summary/order_stats.rs::quantile` |  |
| `rescale` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/rescale.rs::rescale` |  |
| `rmmissing` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/missing/mod.rs::rmmissing` |  |
| `rmoutliers` | datafun | toolbox-m | `toolbox/ml_datafun_rmoutliers/rmoutliers.m` | 仅向量 |
| `rms` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/stats/summary/descriptive.rs::rms` |  |
| `rmse` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/stats/summary/descriptive.rs::rmse` |  |
| `smoothdata` | datafun | toolbox-m | `toolbox/ml_datafun_smoothdata/smoothdata.m` | 显式 movmean 窗口 |
| `smoothdata2` | datafun | toolbox-m | `toolbox/ml_datafun_smoothdata2/smoothdata2.m` | 显式 movmean 窗口 |
| `sort` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/sorting_sets/sort.rs::sort` |  |
| `sortrows` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/sorting_sets/sortrows.rs::sortrows` |  |
| `sortrowsc` | datafun | toolbox-m | `toolbox/ml_datafun_sortrowsc/sortrowsc.m` | MATLAB 对数值矩阵报 `ColNotNumeric`（期望列元胞输入），输入约定未探明，gap |
| `splitapply` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/grouping.rs::splitapply` |  |
| `standardizeMissing` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/missing/mod.rs::standardizeMissing` |  |
| `std` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/reduction/std.rs::std` |  |
| `subspace` | datafun | toolbox-m | `toolbox/ml_datafun_subspace/subspace.m` |  |
| `sum` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/reduction/sum.rs::sum` |  |
| `summary` | datafun | 未实现 | — | 表摘要显示函数，C 类：控制台输出不可数值对比 |
| `tail` | datafun | toolbox-m | `toolbox/ml_datafun_tail/tail.m` |  |
| `topkrows` | datafun | toolbox-m | `toolbox/ml_datafun_topkrows/topkrows.m` |  |
| `trapz` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/reduction/trapz.rs::trapz` |  |
| `trenddecomp` | datafun | toolbox-m | `toolbox/datafun_trenddecomp/trenddecomp.m` | SSA（轨迹矩阵 + 对称特征分解 + 对角平均），默认 lag=floor(N/2)，第 1 主成分=LT，第 2/3=ST 第 1 列。gap：'stl'、NumSeasonal>2 分组、表格输入 |
| `var` | datafun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/reduction/var.rs::var` |  |
| `xcorr` | datafun | toolbox-m | `toolbox/signal/xcorr.m` | 运行时命中来自安装目录 `toolbox/` 副本（`which` 解析到 `F:\软件开发\TensorLab\toolbox\…`），内核注册宏未定位 → 按仓库事实记 `toolbox-m` |
| `xcov` | datafun | toolbox-m | `toolbox/signal/xcov.m` | 运行时命中来自安装目录 `toolbox/` 副本（`which` 解析到 `F:\软件开发\TensorLab\toolbox\…`），内核注册宏未定位 → 按仓库事实记 `toolbox-m` |
| `basicfitdatastat` | datamanager | 未实现 | — |  |
| `brush` | datamanager | 未实现 | — |  |
| `linkdata` | datamanager | 未实现 | — |  |
| `linkplotfunc` | datamanager | 未实现 | — |  |
| `Backend` | datatools | 未实现 | — |  |
| `array2table` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/conversions.rs::array2table` |  |
| `array2timetable` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/timetable.rs::array2timetable` |  |
| `arrayfun` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/acceleration/gpu/arrayfun.rs::arrayfun` |  |
| `caldays` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/datetime/mod.rs::caldays` |  |
| `calendarDuration` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/datetime/mod.rs::calendarDuration` |  |
| `calmonths` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/datetime/mod.rs::calmonths` |  |
| `calquarters` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/datetime/mod.rs::calquarters` |  |
| `calweeks` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/datetime/mod.rs::calweeks` |  |
| `calyears` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/datetime/mod.rs::calyears` |  |
| `cast` | datatypes | toolbox-m | `toolbox/ml_datatypes_cast/cast.m` |  |
| `categorical` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/constructors.rs::categorical` | 内核已实现但 0 参调用会 panic（runmat-runtime `table/containers/categorical.rs:10`），属内核缺陷 |
| `cell` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/cells/core/cell.rs::cell` |  |
| `cell2mat` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/cells/core/cell2mat.rs::cell2mat` |  |
| `cell2struct` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/cells/core/cell2struct.rs::cell2struct` |  |
| `cell2table` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/conversions.rs::cell2table` |  |
| `celldisp` | datatypes | 未实现 | — | 显示 cell 内容，C 类：控制台输出不可数值对比 |
| `cellfun` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/cells/core/cellfun.rs::cellfun` |  |
| `cellplot` | datatypes | 未实现 | — | cell 结构绘图，C 类：图形不可数值对比 |
| `class` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/class.rs::class` | 返回 char 行向量（已对齐 R2026a） |
| `configureDictionary` | datatypes | 未实现 | — | dictionary 配置，C 类：对象不可数值对比 |
| `datetime` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/datetime/mod.rs::datetime` |  |
| `days` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/duration/mod.rs::days` |  |
| `double` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/double.rs::double` |  |
| `enumeration` | datatypes | 未实现 | — | 枚举成员列表，C 类：需 classdef/枚举类 |
| `eventfilter` | datatypes | 未实现 | — | 事件过滤器，C 类：需 classdef/事件 |
| `events` | datatypes | 未实现 | — | 类事件列表，C 类：需 classdef |
| `eventtable` | datatypes | 未实现 | — | 事件表，C 类：需 classdef/事件 |
| `fieldnames` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/structs/core/fieldnames.rs::fieldnames` |  |
| `formattedDisplayText` | datatypes | 未实现 | — | 显示格式化文本，C 类：输出依赖显示设置 |
| `func2str` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/function_handle_text.rs::func2str` |  |
| `function_handle` | datatypes | 未实现 | — | 函数句柄类名，以输出调用报 TooManyOutputs，C 类：不可函数调用 |
| `functions` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/function_metadata.rs::functions` |  |
| `getfield` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/structs/core/getfield.rs::getfield` |  |
| `hours` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/duration/mod.rs::hours` |  |
| `inferiorto` | datatypes | 未实现 | — | 类优先级，C 类：需 classdef |
| `int16` | datatypes | 内核命令 | `kernel::int16` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `int32` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/int32.rs::int32` |  |
| `int64` | datatypes | 内核命令 | `kernel::int64` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `int8` | datatypes | 内核命令 | `kernel::int8` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `isa` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/isa.rs::isa` |  |
| `iscalendarduration` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/datetime/mod.rs::iscalendarduration` |  |
| `iscategorical` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/predicates.rs::iscategorical` |  |
| `iscell` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/cells/core/iscell.rs::iscell` |  |
| `iscom` | datatypes | toolbox-m | `toolbox/datatypes_iscom/iscom.m` | 本平台无 COM，恒 false |
| `isdatetime` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/datetime/mod.rs::isdatetime` |  |
| `isduration` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/duration/mod.rs::isduration` |  |
| `isenum` | datatypes | toolbox-m | `toolbox/ml_datatypes_isenum/isenum.m` | 内核无枚举类，恒 false（gap） |
| `isfield` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/structs/core/isfield.rs::isfield` |  |
| `isfloat` | datatypes | toolbox-m | `toolbox/ml_datatypes_isfloat/isfloat.m` |  |
| `isinteger` | datatypes | toolbox-m | `toolbox/ml_datatypes_isinteger/isinteger.m` |  |
| `isinterface` | datatypes | toolbox-m | `toolbox/datatypes_isinterface/isinterface.m` | 本平台无 COM 接口，恒 false |
| `isjava` | datatypes | toolbox-m | `toolbox/datatypes_isjava/isjava.m` | 本平台无 Java，恒 false |
| `islogical` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/logical/tests/islogical.rs::islogical` |  |
| `ismethod` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/ismethod.rs::ismethod` |  |
| `isnumeric` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/logical/tests/isnumeric.rs::isnumeric` |  |
| `isobject` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/isobject.rs::isobject` |  |
| `isordinal` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/predicates.rs::isordinal` |  |
| `isstruct` | datatypes | toolbox-m | `toolbox/ml_datatypes_isstruct/isstruct.m` |  |
| `istable` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/predicates.rs::istable` |  |
| `istabular` | datatypes | toolbox-m | `toolbox/datatypes_istabular/istabular.m` | 无 table 类型，恒 false |
| `istimetable` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/predicates.rs::istimetable` |  |
| `isUnderlyingType` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/underlying_type.rs::isUnderlyingType` |  |
| `javaArray` | datatypes | 未实现 | — |  |
| `javaMethod` | datatypes | 未实现 | — |  |
| `javaMethodEDT` | datatypes | 未实现 | — |  |
| `javaObject` | datatypes | 未实现 | — |  |
| `javaObjectEDT` | datatypes | 未实现 | — |  |
| `keyHash` | datatypes | 未实现 | — | dictionary 键哈希，C 类：对象不可数值对比 |
| `keyMatch` | datatypes | 未实现 | — | dictionary 键匹配，C 类：对象不可数值对比 |
| `leapseconds` | datatypes | 未实现 | — | 返回闰秒 table，C 类：表对象 |
| `loadobj` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/object_serialization.rs::loadobj` |  |
| `logical` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/logical/ops.rs::logical` |  |
| `mat2cell` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/cells/core/mat2cell.rs::mat2cell` |  |
| `metaclass` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/metaclass.rs::metaclass` |  |
| `methods` | datatypes | 未实现 | — | 方法列表，RunMat 语法保留字无法作函数名，C 类 |
| `methodsview` | datatypes | 未实现 | — |  |
| `milliseconds` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/duration/mod.rs::milliseconds` |  |
| `minutes` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/duration/mod.rs::minutes` |  |
| `missing` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/missing/mod.rs::missing` |  |
| `namedargs2cell` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/common/validation.rs::namedargs2cell` |  |
| `NaT` | datatypes | 未实现 | — | datetime 的 NaT 常量，C 类：datetime 对象不可数值对比 |
| `num2cell` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/cells/core/num2cell.rs::num2cell` |  |
| `orderfields` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/structs/core/orderfields.rs::orderfields` |  |
| `properties` | datatypes | 未实现 | — | 属性列表，C 类：需 classdef |
| `rmfield` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/structs/core/rmfield.rs::rmfield` |  |
| `saveobj` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/object_serialization.rs::saveobj` |  |
| `seconds` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/duration/mod.rs::seconds` |  |
| `setfield` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/structs/core/setfield.rs::setfield` |  |
| `single` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/single.rs::single` |  |
| `str2func` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/function_handle_text.rs::str2func` |  |
| `struct` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/structs/core/struct.rs::struct` |  |
| `struct2cell` | datatypes | toolbox-m | `toolbox/ml_datatypes_struct2cell/struct2cell.m` | 仅标量 struct（struct 数组 gap） |
| `struct2table` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/conversions.rs::struct2table` |  |
| `structfun` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/structs/core/structfun.rs::structfun` |  |
| `superclasses` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/superclasses.rs::superclasses` |  |
| `superiorfloat` | datatypes | toolbox-m | `toolbox/ml_datatypes_superiorfloat/superiorfloat.m` | 仅 1~2 参（无 varargin） |
| `superiorto` | datatypes | 未实现 | — | 类优先级，C 类：需 classdef |
| `swapbytes` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/logical/bit/integer.rs::swapbytes` |  |
| `table` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/constructors.rs::table` |  |
| `table2array` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/conversions.rs::table2array` |  |
| `table2cell` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/conversions.rs::table2cell` |  |
| `table2struct` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/conversions.rs::table2struct` |  |
| `table2timetable` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/timetable.rs::table2timetable` |  |
| `timerange` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/constructors.rs::timerange` |  |
| `timeseries2timetable` | datatypes | 未实现 | — | timeseries 转 timetable，C 类：表/时序对象不可数值对比 |
| `timetable` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/timetable.rs::timetable` |  |
| `timetable2table` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/timetable.rs::timetable2table` |  |
| `timezones` | datatypes | 未实现 | — | 返回 446×4 时区 table，C 类：表对象 |
| `ts2timetable` | datatypes | 未实现 | — | timeseries 转 timetable，C 类：表/时序对象不可数值对比 |
| `typecast` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/typecast.rs::typecast` |  |
| `uint16` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/uint16.rs::uint16` |  |
| `uint32` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/uint32.rs::uint32` |  |
| `uint64` | datatypes | 内核命令 | `kernel::uint64` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `uint8` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/uint8.rs::uint8` |  |
| `underlyingType` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/underlying_type.rs::underlyingType` |  |
| `vartype` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/constructors.rs::vartype` |  |
| `withtol` | datatypes | 未实现 | — | timetable 行时间容差过滤，C 类：表对象不可数值对比 |
| `years` | datatypes | 内核命令 | `runmat-runtime-0.6.2:src/builtins/duration/mod.rs::years` |  |
| `ageCheckCB` | demos | 未实现 | — |  |
| `AgeVerificationCallback` | demos | 未实现 | — |  |
| `ardemo` | demos | 未实现 | — |  |
| `bucky` | demos | 未实现 | — |  |
| `codec` | demos | 未实现 | — |  |
| `cplxdemo` | demos | 未实现 | — |  |
| `cplxgrid` | demos | 未实现 | — |  |
| `cplxmap` | demos | 未实现 | — |  |
| `cplxroot` | demos | 未实现 | — |  |
| `cruller` | demos | 未实现 | — |  |
| `dongarra` | demos | 未实现 | — |  |
| `earthmap` | demos | 未实现 | — |  |
| `evalmcw` | demos | 未实现 | — |  |
| `fibodemo` | demos | 未实现 | — |  |
| `fifteen` | demos | 未实现 | — |  |
| `fitfun` | demos | 未实现 | — |  |
| `fitoutputfun` | demos | 未实现 | — |  |
| `flow` | demos | 未实现 | — |  |
| `graf2d` | demos | 未实现 | — |  |
| `graf2d2` | demos | 未实现 | — |  |
| `graf3d` | demos | 未实现 | — |  |
| `hndlaxis` | demos | 未实现 | — |  |
| `hndlgraf` | demos | 未实现 | — |  |
| `hourlyPanelRadiation` | demos | 未实现 | — |  |
| `humps` | demos | 未实现 | — |  |
| `imagedemo` | demos | 未实现 | — |  |
| `imageext` | demos | 未实现 | — |  |
| `imagesAndVideo` | demos | 未实现 | — |  |
| `imtext` | demos | 未实现 | — |  |
| `klein1` | demos | 未实现 | — |  |
| `knot` | demos | 未实现 | — |  |
| `labeldtips` | demos | 未实现 | — |  |
| `life` | demos | 未实现 | — |  |
| `logodemo` | demos | 未实现 | — |  |
| `makeshow` | demos | 未实现 | — |  |
| `makevase` | demos | 未实现 | — |  |
| `modes` | demos | 未实现 | — |  |
| `penny` | demos | 未实现 | — |  |
| `quivdemo` | demos | 未实现 | — |  |
| `runAndTimeOps` | demos | 未实现 | — |  |
| `solarCorrection` | demos | 未实现 | — |  |
| `soma` | demos | 未实现 | — |  |
| `somasols` | demos | 未实现 | — |  |
| `spharm2` | demos | 未实现 | — |  |
| `spiral` | demos | 未实现 | — |  |
| `spypart` | demos | 未实现 | — |  |
| `ssdisp` | demos | 未实现 | — |  |
| `sshow` | demos | 未实现 | — |  |
| `ssinit` | demos | 未实现 | — |  |
| `sspause` | demos | 未实现 | — |  |
| `superquad` | demos | 未实现 | — |  |
| `tabChangedCB` | demos | 未实现 | — |  |
| `teapotdemo` | demos | 未实现 | — |  |
| `teapotGeometry` | demos | 未实现 | — |  |
| `tori4` | demos | 未实现 | — |  |
| `transpdemo` | demos | 未实现 | — |  |
| `travel` | demos | 未实现 | — |  |
| `truss` | demos | 未实现 | — |  |
| `tube` | demos | 未实现 | — |  |
| `uitabledemo` | demos | 未实现 | — |  |
| `vibes` | demos | 未实现 | — |  |
| `volvec` | demos | 未实现 | — |  |
| `watchoff` | demos | 未实现 | — |  |
| `watchon` | demos | 未实现 | — |  |
| `wernerboy` | demos | 未实现 | — |  |
| `why` | demos | 未实现 | — |  |
| `wrldtrv` | demos | 未实现 | — |  |
| `xpbombs` | demos | 未实现 | — |  |
| `xpklein` | demos | 未实现 | — |  |
| `xppage` | demos | 未实现 | — |  |
| `xpquad` | demos | 未实现 | — |  |
| `xpsound` | demos | 未实现 | — |  |
| `xpsubplt` | demos | 未实现 | — |  |
| `xptext` | demos | 未实现 | — |  |
| `xycrull` | demos | 未实现 | — |  |
| `xyklein` | demos | 未实现 | — |  |
| `dependencyAnalyzer` | dependency | 未实现 | — |  |
| `abs` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/abs.rs::abs` |  |
| `acos` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/trigonometry/acos.rs::acos` |  |
| `acosd` | elfun | toolbox-m | `toolbox/ml-elfun/acosd.m` |  |
| `acosh` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/trigonometry/acosh.rs::acosh` |  |
| `acot` | elfun | toolbox-m | `toolbox/ml-elfun/acot.m` |  |
| `acotd` | elfun | toolbox-m | `toolbox/ml-elfun/acotd.m` |  |
| `acoth` | elfun | toolbox-m | `toolbox/ml-elfun/acoth.m` |  |
| `acsc` | elfun | toolbox-m | `toolbox/ml-elfun/acsc.m` |  |
| `acscd` | elfun | toolbox-m | `toolbox/ml-elfun/acscd.m` |  |
| `acsch` | elfun | toolbox-m | `toolbox/ml-elfun/acsch.m` |  |
| `angle` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/angle.rs::angle` |  |
| `asec` | elfun | toolbox-m | `toolbox/ml-elfun/asec.m` |  |
| `asecd` | elfun | toolbox-m | `toolbox/ml-elfun/asecd.m` |  |
| `asech` | elfun | toolbox-m | `toolbox/ml-elfun/asech.m` |  |
| `asin` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/trigonometry/asin.rs::asin` |  |
| `asind` | elfun | toolbox-m | `toolbox/ml-elfun/asind.m` |  |
| `asinh` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/trigonometry/asinh.rs::asinh` |  |
| `atan` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/trigonometry/atan.rs::atan` |  |
| `atan2` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/trigonometry/atan2.rs::atan2` |  |
| `atan2d` | elfun | toolbox-m | `toolbox/ml-elfun/atan2d.m` |  |
| `atand` | elfun | toolbox-m | `toolbox/ml-elfun/atand.m` |  |
| `atanh` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/trigonometry/atanh.rs::atanh` |  |
| `ceil` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/rounding/ceil.rs::ceil` |  |
| `complex` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/complex.rs::complex` |  |
| `conj` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/conj.rs::conj` |  |
| `cos` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/trigonometry/cos.rs::cos` |  |
| `cosd` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/trigonometry/cosd.rs::cosd` |  |
| `cosh` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/trigonometry/cosh.rs::cosh` |  |
| `cospi` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/trigonometry/cospi.rs::cospi` |  |
| `cot` | elfun | toolbox-m | `toolbox/ml-elfun/cot.m` |  |
| `cotd` | elfun | toolbox-m | `toolbox/ml-elfun/cotd.m` |  |
| `coth` | elfun | toolbox-m | `toolbox/ml-elfun/coth.m` |  |
| `cplxpair` | elfun | toolbox-m | `toolbox/ml-elfun/cplxpair.m` |  |
| `csc` | elfun | toolbox-m | `toolbox/ml-elfun/csc.m` |  |
| `cscd` | elfun | toolbox-m | `toolbox/ml-elfun/cscd.m` |  |
| `csch` | elfun | toolbox-m | `toolbox/ml-elfun/csch.m` |  |
| `deg2rad` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/trigonometry/deg2rad.rs::deg2rad` |  |
| `exp` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/exp.rs::exp` |  |
| `expm1` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/expm1.rs::expm1` |  |
| `fix` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/rounding/fix.rs::fix` |  |
| `floor` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/rounding/floor.rs::floor` |  |
| `hypot` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/hypot.rs::hypot` |  |
| `imag` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/imag.rs::imag` |  |
| `isreal` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/logical/tests/isreal.rs::isreal` |  |
| `log` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/log.rs::log` |  |
| `log10` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/log10.rs::log10` |  |
| `log1p` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/log1p.rs::log1p` |  |
| `log2` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/log2.rs::log2` |  |
| `mod` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/rounding/mod.rs::mod` |  |
| `nextpow2` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/nextpow2.rs::nextpow2` |  |
| `nthroot` | elfun | toolbox-m | `toolbox/ml-elfun/nthroot.m` |  |
| `pow2` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/pow2.rs::pow2` |  |
| `rad2deg` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/trigonometry/rad2deg.rs::rad2deg` |  |
| `real` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/real.rs::real` |  |
| `reallog` | elfun | toolbox-m | `toolbox/ml-elfun/reallog.m` |  |
| `realpow` | elfun | toolbox-m | `toolbox/ml-elfun/realpow.m` |  |
| `realsqrt` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/realsqrt.rs::realsqrt` |  |
| `rem` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/rounding/rem.rs::rem` |  |
| `round` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/rounding/round.rs::round` |  |
| `sec` | elfun | toolbox-m | `toolbox/ml-elfun/sec.m` |  |
| `secd` | elfun | toolbox-m | `toolbox/ml-elfun/secd.m` |  |
| `sech` | elfun | toolbox-m | `toolbox/ml-elfun/sech.m` |  |
| `sign` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/sign.rs::sign` |  |
| `sin` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/trigonometry/sin.rs::sin` |  |
| `sind` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/trigonometry/sind.rs::sind` |  |
| `sinh` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/trigonometry/sinh.rs::sinh` |  |
| `sinpi` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/trigonometry/sinpi.rs::sinpi` |  |
| `sqrt` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/sqrt.rs::sqrt` |  |
| `tan` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/trigonometry/tan.rs::tan` |  |
| `tand` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/trigonometry/tand.rs::tand` |  |
| `tanh` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/trigonometry/tanh.rs::tanh` |  |
| `unwrap` | elfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/signal/unwrap.rs::unwrap` |  |
| `accumarray` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/grouping.rs::accumarray` |  |
| `allfinite` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/logical/tests/allfinite.rs::allfinite` |  |
| `anymissing` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/missing/mod.rs::anymissing` |  |
| `anynan` | elmat | toolbox-m | `toolbox/ml-elmat/anynan.m` |  |
| `blkdiag` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/shape/blkdiag.rs::blkdiag` |  |
| `bsxfun` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/bsxfun.rs::bsxfun` |  |
| `cat` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/shape/cat.rs::cat` |  |
| `circshift` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/shape/circshift.rs::circshift` |  |
| `combinations` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/grouping.rs::combinations` |  |
| `compan` | elmat | toolbox-m | `toolbox/ml-elmat/compan.m` |  |
| `createArray` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/creation/fill.rs::createArray` |  |
| `diag` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/shape/diag.rs::diag` |  |
| `eps` | elmat | 内核命令 | `kernel::eps` | 常量：以字面量/常量名提供，`str2func` 解析不到（实测可用：`pi*2 = 6.28319`、`1+2i`） |
| `eye` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/creation/eye.rs::eye` |  |
| `false` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/creation/true_false.rs::false` |  |
| `find` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/indexing/find.rs::find` |  |
| `flintmax` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/numeric_limits.rs::flintmax` |  |
| `flip` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/shape/flip.rs::flip` |  |
| `flipdim` | elmat | toolbox-m | `toolbox/ml-elmat/flipdim.m` |  |
| `fliplr` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/shape/fliplr.rs::fliplr` |  |
| `flipud` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/shape/flipud.rs::flipud` |  |
| `freqspace` | elmat | toolbox-m | `toolbox/ml-elmat/freqspace.m` |  |
| `gallery` | elmat | toolbox-m | `toolbox/ml-elmat/gallery.m` |  |
| `hadamard` | elmat | toolbox-m | `toolbox/ml-elmat/hadamard.m` |  |
| `hankel` | elmat | toolbox-m | `toolbox/ml-elmat/hankel.m` |  |
| `height` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/predicates.rs::height` |  |
| `hilb` | elmat | toolbox-m | `toolbox/ml-elmat/hilb.m` |  |
| `i` | elmat | 内核命令 | `kernel::i` | 常量：以字面量/常量名提供，`str2func` 解析不到（实测可用：`pi*2 = 6.28319`、`1+2i`） |
| `ind2sub` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/indexing/ind2sub.rs::ind2sub` |  |
| `Inf` | elmat | 内核命令 | `kernel::Inf` | 常量：以字面量/常量名提供，`str2func` 解析不到（实测可用：`pi*2 = 6.28319`、`1+2i`） |
| `intmax` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/numeric_limits.rs::intmax` |  |
| `intmin` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/numeric_limits.rs::intmin` |  |
| `invhilb` | elmat | toolbox-m | `toolbox/ml-elmat/invhilb.m` |  |
| `ipermute` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/shape/ipermute.rs::ipermute` |  |
| `iscolumn` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/introspection/iscolumn.rs::iscolumn` |  |
| `isempty` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/introspection/isempty.rs::isempty` |  |
| `isequal` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/logical/rel/isequal.rs::isequal` |  |
| `isequaln` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/logical/rel/isequal.rs::isequaln` |  |
| `isequalwithequalnans` | elmat | toolbox-m | `toolbox/ml-elmat/isequalwithequalnans.m` |  |
| `isfinite` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/logical/tests/isfinite.rs::isfinite` |  |
| `isinf` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/logical/tests/isinf.rs::isinf` |  |
| `ismatrix` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/introspection/ismatrix.rs::ismatrix` |  |
| `isnan` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/logical/tests/isnan.rs::isnan` |  |
| `isrow` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/introspection/isrow.rs::isrow` |  |
| `isscalar` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/introspection/isscalar.rs::isscalar` |  |
| `isvector` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/introspection/isvector.rs::isvector` |  |
| `j` | elmat | 内核命令 | `kernel::j` | 常量：以字面量/常量名提供，`str2func` 解析不到（实测可用：`pi*2 = 6.28319`、`1+2i`） |
| `length` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/introspection/length.rs::length` |  |
| `linspace` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/creation/linspace.rs::linspace` |  |
| `logspace` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/creation/logspace.rs::logspace` |  |
| `magic` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/creation/magic.rs::magic` |  |
| `maxNumCompThreads` | elmat | toolbox-m | `toolbox/ml-elmat/maxNumCompThreads.m` |  |
| `meshgrid` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/creation/meshgrid.rs::meshgrid` |  |
| `NaN` | elmat | 内核命令 | `kernel::NaN` | 常量：以字面量/常量名提供，`str2func` 解析不到（实测可用：`pi*2 = 6.28319`、`1+2i`） |
| `ndgrid` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/creation/ndgrid.rs::ndgrid` |  |
| `ndims` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/introspection/ndims.rs::ndims` |  |
| `numel` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/introspection/numel.rs::numel` |  |
| `ones` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/creation/ones.rs::ones` |  |
| `paddata` | elmat | toolbox-m | `toolbox/ml-elmat/paddata.m` |  |
| `pascal` | elmat | toolbox-m | `toolbox/ml-elmat/pascal.m` |  |
| `permute` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/shape/permute.rs::permute` |  |
| `pi` | elmat | 内核命令 | `kernel::pi` | 常量：以字面量/常量名提供，`str2func` 解析不到（实测可用：`pi*2 = 6.28319`、`1+2i`） |
| `realmax` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/numeric_limits.rs::realmax` |  |
| `realmin` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/numeric_limits.rs::realmin` |  |
| `repelem` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/shape/repelem.rs::repelem` |  |
| `repmat` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/shape/repmat.rs::repmat` |  |
| `reshape` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/shape/reshape.rs::reshape` |  |
| `resize` | elmat | toolbox-m | `toolbox/ml-elmat/resize.m` |  |
| `rosser` | elmat | toolbox-m | `toolbox/ml-elmat/rosser.m` |  |
| `rot90` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/shape/rot90.rs::rot90` |  |
| `shiftdim` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/shape/shiftdim.rs::shiftdim` |  |
| `size` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/introspection/size.rs::size` |  |
| `squeeze` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/shape/squeeze.rs::squeeze` |  |
| `sub2ind` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/indexing/sub2ind.rs::sub2ind` |  |
| `toeplitz` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/shape/toeplitz.rs::toeplitz` |  |
| `tril` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/shape/tril.rs::tril` |  |
| `trimdata` | elmat | toolbox-m | `toolbox/ml-elmat/trimdata.m` |  |
| `triu` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/shape/triu.rs::triu` |  |
| `true` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/creation/true_false.rs::true` |  |
| `vander` | elmat | toolbox-m | `toolbox/ml-elmat/vander.m` |  |
| `width` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/predicates.rs::width` |  |
| `wilkinson` | elmat | toolbox-m | `toolbox/ml-elmat/wilkinson.m` |  |
| `zeros` | elmat | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/creation/zeros.rs::zeros` |  |
| `clib` | external | 未实现 | — |  |
| `clibArray` | external | 未实现 | — |  |
| `clibConfiguration` | external | 未实现 | — |  |
| `clibConvertArray` | external | 未实现 | — |  |
| `clibIsNull` | external | 未实现 | — |  |
| `clibIsReadOnly` | external | 未实现 | — |  |
| `clibPublishInterfaceWorkflow` | external | 未实现 | — |  |
| `clibRelease` | external | 未实现 | — |  |
| `dotnetenv` | external | 未实现 | — |  |
| `enableNETfromNetworkDrive` | external | 未实现 | — |  |
| `jenv` | external | 未实现 | — |  |
| `jsondecode` | external | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/json/jsondecode.rs::jsondecode` |  |
| `jsonencode` | external | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/json/jsonencode.rs::jsonencode` |  |
| `py` | external | 未实现 | — |  |
| `pyenv` | external | 未实现 | — |  |
| `pyrun` | external | 未实现 | — |  |
| `pyrunfile` | external | 未实现 | — |  |
| `pyversion` | external | 未实现 | — |  |
| `weboptions` | external | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/http/weboptions.rs::weboptions` |  |
| `webread` | external | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/http/webread.rs::webread` |  |
| `websave` | external | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/http/compat.rs::websave` |  |
| `webwrite` | external | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/http/webwrite.rs::webwrite` |  |
| `filebrowser` | filebrowser | 未实现 | — |  |
| `findOneDriveSyncRootsOnMac` | filesystem | 未实现 | — |  |
| `openFindfiles_uiDebug` | findfiles_ui | 未实现 | — |  |
| `bvp4c` | funfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/bvp/bvp4c.rs::bvp4c` |  |
| `bvp5c` | funfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/bvp/bvp5c.rs::bvp5c` |  |
| `bvpget` | funfun | toolbox-m | `toolbox/ml_funfun_bvpget/bvpget.m` | varargin 解锁后实现 |
| `bvpinit` | funfun | toolbox-m | `toolbox/ml_funfun_bvpinit/bvpinit.m` | 初始网格/常数行铺开；函数型 yinit 为 gap |
| `bvpset` | funfun | toolbox-m | `toolbox/ml_funfun_bvpset/bvpset.m` | varargin 解锁后实现 |
| `bvpxtend` | funfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/bvp/bvpxtend.rs::bvpxtend` |  |
| `dblquad` | funfun | toolbox-m | `toolbox/ml_funfun_dblquad/dblquad.m` | integral2 实现的 legacy 别名 |
| `dde23` | funfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/dde/dde23.rs::dde23` |  |
| `ddeget` | funfun | toolbox-m | `toolbox/ml_funfun_ddeget/ddeget.m` | varargin 解锁后实现 |
| `ddensd` | funfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/dde/ddensd.rs::ddensd` |  |
| `ddesd` | funfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/dde/ddesd.rs::ddesd` |  |
| `ddeset` | funfun | toolbox-m | `toolbox/ml_funfun_ddeset/ddeset.m` | varargin 解锁后实现 |
| `decic` | funfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/ode/decic.rs::decic` |  |
| `deval` | funfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/ode/deval.rs::deval` |  |
| `fcnchk` | funfun | toolbox-m | `toolbox/ml_funfun_fcnchk/fcnchk.m` | 句柄/函数名转句柄；KIND/NARGS 与 inline 表达式为 gap |
| `inline` | funfun | 未实现 | — |  |
| `inlineeval` | funfun | 未实现 | — |  |
| `integral` | funfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/optim/integral.rs::integral` |  |
| `integral2` | funfun | toolbox-m | `toolbox/ml_funfun_integral2/integral2.m` | 向量化复合 Simpson；tol/ArrayValued 为 gap |
| `integral3` | funfun | toolbox-m | `toolbox/ml_funfun_integral3/integral3.m` | Z Simpson 套 (X,Y) 向量化 Simpson |
| `numjac` | funfun | toolbox-m | `toolbox/ml_funfun_numjac/numjac.m` | 7 参数位置签名；前向差分；稀疏/G/vectorized 与 cell THRESH 为 gap |
| `ode` | funfun | 未实现 | — |  |
| `ode113` | funfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/ode/ode113.rs::ode113` |  |
| `ode15i` | funfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/ode/ode15i.rs::ode15i` |  |
| `ode15s` | funfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/ode/ode15s.rs::ode15s` |  |
| `ode23` | funfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/ode/ode23.rs::ode23` |  |
| `ode23s` | funfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/ode/ode23s.rs::ode23s` |  |
| `ode23t` | funfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/ode/ode23t.rs::ode23t` |  |
| `ode23tb` | funfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/ode/ode23tb.rs::ode23tb` |  |
| `ode45` | funfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/ode/ode45.rs::ode45` |  |
| `ode78` | funfun | 内核命令 | `runmat-runtime/src/builtins/math/ode/ode78.rs` + `ode/extrapolation.rs` | RK4 子步 Richardson 外推（3 级消去 = 7 阶）；非 Verner 系数复刻（clean-room）。gap：Events/Mass/非标量 AbsTol/'Jacobian' |
| `ode89` | funfun | 内核命令 | `runmat-runtime/src/builtins/math/ode/ode89.rs` + `ode/extrapolation.rs` | 同 ode78，4 级消去 = 8 阶 |
| `odeDelay` | funfun | 未实现 | — |  |
| `odeEvent` | funfun | 未实现 | — |  |
| `odeexamples` | funfun | 未实现 | — |  |
| `odeget` | funfun | toolbox-m | `toolbox/ml_funfun_odeget/odeget.m` | 内核 fork 解锁 varargin 后实现 |
| `odeJacobian` | funfun | 未实现 | — |  |
| `odeMassMatrix` | funfun | 未实现 | — |  |
| `odephas2` | funfun | 未实现 | — |  |
| `odephas3` | funfun | 未实现 | — |  |
| `odeplot` | funfun | 未实现 | — |  |
| `odeprint` | funfun | 未实现 | — |  |
| `odeSensitivity` | funfun | 未实现 | — |  |
| `odeset` | funfun | toolbox-m | `toolbox/ml_funfun_odeset/odeset.m` | 内核 fork 解锁 varargin 后实现 |
| `odextend` | funfun | 内核命令 | `runmat-runtime/src/builtins/math/ode/odextend.rs` | 按 `sol.solver` 续算；`[]` odefun 复用 `sol.extdata.odefun`；y0 覆盖末点；tfinal 在区间内返回原解。依赖本批补的 ODE 单输出解结构（solver/extdata/x/y/stats/idata.yp）。gap：idata.f3d 稠密输出、extdata.varargin |
| `pdepe` | funfun | 未实现 | — | **阻塞（性能，非语法）**：K41（多输出匿名函数）已修复，pdefun/bcfun 现在可在用例脚本用 `@(...) deal(...)` 构造；但 VM 匿名回调约 2.3ms/次（K43），方法线每次 RHS 需 ~Nx+faces 次回调，一个 Nx=10、span=0.05 的热方程即需上千次回调 → 分钟级，超出 120s 用例预算。R2026a 单输出返回 **Nt×Nx 数值矩阵**（非结构体，已实测）。待内核 Rust 侧实现或 JIT 快速路径 |
| `pdeval` | funfun | 未实现 | — | 依赖 pdepe 解矩阵；同 pdepe 阻塞（线性插值实现本身 trivial，但无可对比的解来源且共用回调成本） |
| `quad` | funfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/optim/quad.rs::quad` |  |
| `quad2d` | funfun | toolbox-m | `toolbox/ml_funfun_quad2d/quad2d.m` | integral2 实现的 legacy 别名 |
| `quadgk` | funfun | toolbox-m | `toolbox/ml_funfun_quadgk/quadgk.m` | 复合 Simpson；tol/waypoint/向量输出 gap |
| `quadl` | funfun | toolbox-m | `toolbox/ml_funfun_quadl/quadl.m` | 复合 Simpson；tol 选项 gap |
| `quadv` | funfun | toolbox-m | `toolbox/ml_funfun_quadv/quadv.m` | 复合 Simpson；tol 选项 gap |
| `symvar` | funfun | 未实现 | — |  |
| `triplequad` | funfun | toolbox-m | `toolbox/ml_funfun_triplequad/triplequad.m` | Z Simpson 套 (X,Y) 向量化 Simpson |
| `vectorize` | funfun | toolbox-m | `toolbox/ml_funfun_vectorize/vectorize.m` |  |
| `addpath` | general | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/addpath.rs::addpath` |  |
| `addPath` | general | 未实现 | — | RunMat 大小写敏感：`addpath`（小写）已实现并注册，`addPath` 未注册（MATLAB 侧大小写不敏感） |
| `batchStartupOptionUsed` | general | 未实现 | — |  |
| `bench` | general | 未实现 | — | 计时基准（非确定），C 类：不可数值对比 |
| `calllib` | general | 未实现 | — |  |
| `cd` | general | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/cd.rs::cd` |  |
| `clear` | general | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/clear.rs::clear` + `crates/tl-toolbox/src/lib.rs::clear` | TensorLab 宿主命令（非 m 内置）；已实现；0 参调用会清空工作区，单独进程验证 |
| `clearvars` | general | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/clearvars.rs::clearvars` | 已实现；0 参调用会清空工作区，单独进程验证 |
| `depfunprophelper` | general | 未实现 | — |  |
| `diary` | general | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/diary.rs::diary` |  |
| `echo` | general | 未实现 | — | 回显开关（无输出），C 类 |
| `exit` | general | 未实现 | — |  |
| `finfo` | general | 未实现 | — | R2026a 中为文件信息（`finfo('double')` 报「未找到文件」），非浮点信息，C 类 |
| `format` | general | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/format.rs::format` |  |
| `genpath` | general | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/genpath.rs::genpath` |  |
| `import` | general | 未实现 | — | 命名空间导入（副作用），C 类 |
| `inmem` | general | 未实现 | — | 内存函数列表（会话相关非确定），C 类 |
| `isMATLABReleaseOlderThan` | general | toolbox-m | `toolbox/ml_general_isMATLABReleaseOlderThan/isMATLABReleaseOlderThan.m` | 版本固定 R2026a |
| `isstudent` | general | toolbox-m | `toolbox/ml_general_isstudent/isstudent.m` | 无许可证概念，恒 false（gap） |
| `java` | general | 未实现 | — |  |
| `javaaddpath` | general | 未实现 | — |  |
| `javaclasspath` | general | 未实现 | — |  |
| `javarmpath` | general | 未实现 | — |  |
| `libfunctions` | general | 未实现 | — |  |
| `libfunctionsview` | general | 未实现 | — |  |
| `libisloaded` | general | 未实现 | — |  |
| `libpointer` | general | 未实现 | — |  |
| `libstruct` | general | 未实现 | — |  |
| `load` | general | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/mat/load.rs::load` |  |
| `loadlibrary` | general | 未实现 | — |  |
| `logo` | general | 未实现 | — |  |
| `matlab` | general | 未实现 | — |  |
| `matlabpath` | general | 未实现 | — | 机器相关路径字符串，C 类：不可数值对比 |
| `matlabRelease` | general | 未实现 | — | 返回含 string/datetime 字段的 matlabRelease 对象，C 类：不可数值对比 |
| `membrane` | general | 未实现 | — | L 型膜演示（3 模式），黑盒无法精确复刻，C 类/gap |
| `mex` | general | 内核命令 | `crates/tl-toolbox/src/lib.rs::mex` | TensorLab 宿主命令（非 m 内置） |
| `mexdebug` | general | 未实现 | — |  |
| `mexext` | general | toolbox-m | `toolbox/ml_general_mexext/mexext.m` | 仅无参形式（`'all'` 表为 gap） |
| `namelengthmax` | general | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/identifiers.rs::namelengthmax` |  |
| `open` | general | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/open.rs::open` |  |
| `path` | general | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/path.rs::path` |  |
| `path2rc` | general | 未实现 | — |  |
| `pcode` | general | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/pcode.rs::pcode` |  |
| `perl` | general | 未实现 | — |  |
| `preferences` | general | 未实现 | — |  |
| `pwd` | general | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/pwd.rs::pwd` |  |
| `quit` | general | 未实现 | — |  |
| `rehash` | general | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/compat.rs::rehash` |  |
| `rmpath` | general | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/rmpath.rs::rmpath` |  |
| `save` | general | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/mat/save.rs::save` | 内核命中但需 RunMat 兼容开关：save: value of type 'MException(MException { identifier: "rm |
| `saveas` | general | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/figure_persistence.rs::saveas` |  |
| `savepath` | general | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/savepath.rs::savepath` |  |
| `setmcrappkeys` | general | 未实现 | — |  |
| `syntax` | general | 未实现 | — | 语法帮助显示，C 类 |
| `toolboxdir` | general | 未实现 | — | 机器相关工具箱路径，C 类 |
| `type` | general | 未实现 | — | 文件内容显示，C 类 |
| `unloadlibrary` | general | 未实现 | — |  |
| `usejava` | general | 未实现 | — |  |
| `verLessThan` | general | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/runtime_compat.rs::verLessThan` |  |
| `which` | general | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/which.rs::which` |  |
| `who` | general | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/who.rs::who` |  |
| `whos` | general | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/whos.rs::whos` |  |
| `gitclone` | git | 未实现 | — |  |
| `gitinit` | git | 未实现 | — |  |
| `gitrepo` | git | 未实现 | — |  |
| `digraph` | graphfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/graph/mod.rs::digraph` |  |
| `graph` | graphfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/graph/mod.rs::graph` |  |
| `abyss` | graphics | 未实现 | — |  |
| `adddatadlg` | graphics | 未实现 | — |  |
| `addsubplot` | graphics | 未实现 | — |  |
| `addToolbarExplorationButtons` | graphics | 未实现 | — |  |
| `alim` | graphics | 未实现 | — |  |
| `alpha` | graphics | 未实现 | — |  |
| `alphamap` | graphics | 未实现 | — |  |
| `ancestor` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/ancestor.rs::ancestor` |  |
| `animatedline` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/animatedline.rs::animatedline` |  |
| `annotation` | graphics | 未实现 | — |  |
| `area` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/area.rs::area` |  |
| `autumn` | graphics | 内核命令 | `kernel::autumn` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `axes` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/axes.rs::axes` |  |
| `axescheck` | graphics | 未实现 | — |  |
| `axis` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/cmds.rs::axis` |  |
| `axtoolbar` | graphics | 未实现 | — |  |
| `axtoolbarbtn` | graphics | 未实现 | — |  |
| `bar` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/bar.rs::bar` |  |
| `bar3` | graphics | 未实现 | — |  |
| `bar3h` | graphics | 未实现 | — |  |
| `barh` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/bar.rs::barh` |  |
| `binscatter` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/stats/summary/binscatter.rs::binscatter` |  |
| `bone` | graphics | 内核命令 | `kernel::bone` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `box` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/cmds.rs::box` |  |
| `boxchart` | graphics | 未实现 | — |  |
| `brighten` | graphics | toolbox-m | `toolbox/graphics_brighten/brighten.m` | BETA>0 → MAP.^(1-BETA)，BETA<=0 → MAP.^(1/(1+BETA))，截断 [0,1] |
| `bubblechart` | graphics | 未实现 | — |  |
| `bubblechart3` | graphics | 未实现 | — |  |
| `bubblecloud` | graphics | 未实现 | — |  |
| `bubblelegend` | graphics | 未实现 | — |  |
| `bubblelim` | graphics | 未实现 | — |  |
| `bubblesize` | graphics | 未实现 | — |  |
| `bwcontr` | graphics | 未实现 | — |  |
| `camdolly` | graphics | 未实现 | — |  |
| `cameramenu` | graphics | 未实现 | — |  |
| `cameratoolbar` | graphics | 未实现 | — |  |
| `camlight` | graphics | 未实现 | — |  |
| `camlookat` | graphics | 未实现 | — |  |
| `camorbit` | graphics | 未实现 | — |  |
| `campan` | graphics | 未实现 | — |  |
| `campos` | graphics | 未实现 | — |  |
| `camproj` | graphics | 未实现 | — |  |
| `camroll` | graphics | 未实现 | — |  |
| `camrotate` | graphics | 未实现 | — |  |
| `camtarget` | graphics | 未实现 | — |  |
| `camup` | graphics | 未实现 | — |  |
| `camva` | graphics | 未实现 | — |  |
| `camzoom` | graphics | 未实现 | — |  |
| `capturescreen` | graphics | 未实现 | — |  |
| `caxis` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/caxis.rs::caxis` |  |
| `cla` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/cmds.rs::cla` |  |
| `clabel` | graphics | 未实现 | — |  |
| `clf` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/clf.rs::clf` |  |
| `clim` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/clim.rs::clim` |  |
| `close` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/close/mod.rs::close` |  |
| `closereq` | graphics | 未实现 | — |  |
| `cmapeditor` | graphics | 未实现 | — |  |
| `cmpermute` | graphics | 未实现 | — |  |
| `colorbar` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/cmds.rs::colorbar` |  |
| `colorcube` | graphics | 内核命令 | `kernel::colorcube` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `colordef` | graphics | 未实现 | — |  |
| `colormap` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/cmds.rs::colormap` |  |
| `colormapeditor` | graphics | 未实现 | — |  |
| `colormaplist` | graphics | 未实现 | — |  |
| `colornone` | graphics | 未实现 | — |  |
| `colororder` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/colororder.rs::colororder` |  |
| `colstyle` | graphics | 未实现 | — |  |
| `comet` | graphics | 未实现 | — |  |
| `comet3` | graphics | 未实现 | — |  |
| `compass` | graphics | 未实现 | — |  |
| `compassplot` | graphics | 未实现 | — |  |
| `coneplot` | graphics | 未实现 | — |  |
| `constantplane` | graphics | 未实现 | — |  |
| `contour` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/contour.rs::contour` |  |
| `contour3` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/contour3.rs::contour3` |  |
| `contourc` | graphics | 未实现 | — |  |
| `contourf` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/contourf.rs::contourf` |  |
| `contours` | graphics | 未实现 | — |  |
| `contourslice` | graphics | 未实现 | — |  |
| `contrast` | graphics | 未实现 | — |  |
| `cool` | graphics | 内核命令 | `kernel::cool` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `copper` | graphics | 内核命令 | `kernel::copper` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `copygraphics` | graphics | 未实现 | — |  |
| `copyobj` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/copyobj.rs::copyobj` |  |
| `copyoptionsfcn` | graphics | 未实现 | — |  |
| `curl` | graphics | 未实现 | — |  |
| `cylinder` | graphics | 未实现 | — |  |
| `daspect` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/daspect.rs::daspect` |  |
| `datachildren` | graphics | 未实现 | — |  |
| `datacursormode` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/datacursormode.rs::datacursormode` |  |
| `datatip` | graphics | 未实现 | — |  |
| `dataTipInteraction` | graphics | 未实现 | — |  |
| `dataTipTextRow` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/data_tip_text_row.rs::dataTipTextRow` |  |
| `dateTickPicker` | graphics | 未实现 | — |  |
| `datetickstr` | graphics | 未实现 | — |  |
| `defaulterrorcallback` | graphics | 未实现 | — |  |
| `defaultItemHitCallback` | graphics | 未实现 | — |  |
| `deselectall` | graphics | 未实现 | — |  |
| `diffuse` | graphics | 未实现 | — |  |
| `disableDefaultInteractivity` | graphics | 未实现 | — |  |
| `divergence` | graphics | 未实现 | — |  |
| `doclick` | graphics | 未实现 | — |  |
| `dokeypress` | graphics | 未实现 | — |  |
| `domymenu` | graphics | 未实现 | — |  |
| `donutchart` | graphics | 未实现 | — |  |
| `doresize` | graphics | 未实现 | — |  |
| `drawnow` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/drawnow.rs::drawnow` |  |
| `editInteraction` | graphics | 未实现 | — |  |
| `ellipsoid` | graphics | 未实现 | — |  |
| `enableDefaultInteractivity` | graphics | 未实现 | — |  |
| `enableLegacyExplorationModes` | graphics | 未实现 | — |  |
| `enddrag` | graphics | 未实现 | — |  |
| `errorbar` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/errorbar.rs::errorbar` |  |
| `etreeplot` | graphics | 未实现 | — |  |
| `exportapp` | graphics | 未实现 | — |  |
| `exportgraphics` | graphics | 未实现 | — |  |
| `exportsetupdlg` | graphics | 未实现 | — |  |
| `feather` | graphics | 未实现 | — |  |
| `figcopytemplatelistener` | graphics | 未实现 | — |  |
| `figcopytemplatelistener_legacy` | graphics | 未实现 | — |  |
| `figtoolset` | graphics | 未实现 | — |  |
| `figure` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/figure.rs::figure` |  |
| `figuredeletedlistener` | graphics | 未实现 | — |  |
| `figureheaderdlg` | graphics | 未实现 | — |  |
| `figurepalette` | graphics | 未实现 | — |  |
| `figureToolbarCreateFcn` | graphics | 未实现 | — |  |
| `fill` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/fill.rs::fill` |  |
| `fill3` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/fill3.rs::fill3` |  |
| `findall` | graphics | 未实现 | — |  |
| `findobj` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/findobj.rs::findobj` |  |
| `findprinters` | graphics | 未实现 | — |  |
| `flag` | graphics | toolbox-m | `toolbox/graphics_flag/flag.m` | 4 色循环 colormap |
| `fliplightness` | graphics | 未实现 | — |  |
| `fontname` | graphics | 未实现 | — |  |
| `fontsize` | graphics | 未实现 | — |  |
| `frame2im` | graphics | toolbox-m | `toolbox/graphics_frame2im/frame2im.m` | 返回 frame 的 cdata/colormap |
| `gca` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/gca.rs::gca` |  |
| `gcbf` | graphics | 未实现 | — |  |
| `gcbo` | graphics | 未实现 | — |  |
| `gcf` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/gcf.rs::gcf` |  |
| `gco` | graphics | 未实现 | — |  |
| `geoaxes` | graphics | 未实现 | — |  |
| `geobasemap` | graphics | 未实现 | — |  |
| `geobubble` | graphics | 未实现 | — |  |
| `geodensityplot` | graphics | 未实现 | — |  |
| `geolimits` | graphics | 未实现 | — |  |
| `geoplot` | graphics | 未实现 | — |  |
| `geoscatter` | graphics | 未实现 | — |  |
| `geotickformat` | graphics | 未实现 | — |  |
| `get` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/get.rs::get` |  |
| `getappdata` | graphics | 未实现 | — |  |
| `getcolumn` | graphics | 未实现 | — |  |
| `getcrosssection` | graphics | 未实现 | — |  |
| `getfigurefordesktopclient` | graphics | 未实现 | — |  |
| `getFigureToolManager` | graphics | 未实现 | — |  |
| `getframe` | graphics | 未实现 | — |  |
| `getobj` | graphics | 未实现 | — |  |
| `getorcreateobj` | graphics | 未实现 | — |  |
| `getplotbrowserproptable` | graphics | 未实现 | — |  |
| `getplottool` | graphics | 未实现 | — |  |
| `getprinttemplate` | graphics | 未实现 | — |  |
| `getscribecontextmenu` | graphics | 未实现 | — |  |
| `getscribeobjectdata` | graphics | 未实现 | — |  |
| `getselectobjects` | graphics | 未实现 | — |  |
| `gobjects` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/gobjects.rs::gobjects` |  |
| `gplot` | graphics | 未实现 | — |  |
| `gray` | graphics | 内核命令 | `kernel::gray` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `graymon` | graphics | 未实现 | — |  |
| `grid` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/cmds.rs::grid` |  |
| `groot` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/groot.rs::groot` |  |
| `gtext` | graphics | 未实现 | — |  |
| `hasbehavior` | graphics | 未实现 | — |  |
| `heatmap` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/heatmap.rs::heatmap` |  |
| `hex2rgb` | graphics | 未实现 | — |  |
| `hgaddbehavior` | graphics | 未实现 | — |  |
| `hgbehaviorfactory` | graphics | 未实现 | — |  |
| `hgclose` | graphics | 未实现 | — |  |
| `hgconvertunits` | graphics | 未实现 | — |  |
| `hgdisp` | graphics | 未实现 | — |  |
| `hgexport` | graphics | 未实现 | — |  |
| `hgfeval` | graphics | 未实现 | — |  |
| `hggetbehavior` | graphics | 未实现 | — |  |
| `hggetdisp` | graphics | 未实现 | — |  |
| `hggroup` | graphics | 未实现 | — |  |
| `hgload` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/figure_persistence.rs::hgload` |  |
| `hgrc` | graphics | 未实现 | — |  |
| `hgsave` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/figure_persistence.rs::hgsave` |  |
| `hgsetdisp` | graphics | 未实现 | — |  |
| `hgtransform` | graphics | 未实现 | — |  |
| `hidden` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/cmds.rs::hidden` |  |
| `hist` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/hist.rs::hist` |  |
| `histogram` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/histogram.rs::histogram` |  |
| `histogram2` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/histogram2.rs::histogram2` |  |
| `hold` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/hold.rs::hold` |  |
| `hot` | graphics | 内核命令 | `kernel::hot` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `hsv` | graphics | toolbox-m | `toolbox/graphics_hsv/hsv.m` | hue 轮 + 内核 hsv2rgb |
| `im2frame` | graphics | toolbox-m | `toolbox/graphics_im2frame/im2frame.m` | 索引图→uint8 0 基 cdata + colormap；真彩色×255 |
| `im2java` | graphics | 未实现 | — |  |
| `image` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/image.rs::image` |  |
| `imagesc` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/imagesc.rs::imagesc` |  |
| `imapprox` | graphics | 未实现 | — |  |
| `interpstreamspeed` | graphics | 未实现 | — |  |
| `is2D` | graphics | 未实现 | — |  |
| `isappdata` | graphics | 未实现 | — |  |
| `isgraphics` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/isgraphics.rs::isgraphics` |  |
| `ishandle` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/ishandle.rs::ishandle` |  |
| `ishghandle` | graphics | 未实现 | — |  |
| `ishold` | graphics | 未实现 | — |  |
| `isocaps` | graphics | 未实现 | — |  |
| `isocolors` | graphics | 未实现 | — |  |
| `isonormals` | graphics | 未实现 | — |  |
| `isosurface` | graphics | 未实现 | — |  |
| `isplotchild` | graphics | 未实现 | — |  |
| `javaAddLsnrsToFigure` | graphics | 未实现 | — |  |
| `javaGetHandles` | graphics | 未实现 | — |  |
| `jet` | graphics | 内核命令 | `kernel::jet` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `jpropeditutils` | graphics | 未实现 | — |  |
| `legend` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/legend.rs::legend` |  |
| `legendcolorbarlayout` | graphics | 未实现 | — |  |
| `legendinfo` | graphics | 未实现 | — |  |
| `light` | graphics | 未实现 | — |  |
| `lightangle` | graphics | 未实现 | — |  |
| `lighting` | graphics | 未实现 | — |  |
| `line` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/line.rs::line` |  |
| `lines` | graphics | 内核命令 | `kernel::lines` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `linestyleorder` | graphics | 未实现 | — |  |
| `linkaxes` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/linkaxes.rs::linkaxes` |  |
| `linkprop` | graphics | 未实现 | — |  |
| `loglog` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/loglog.rs::loglog` |  |
| `makebars` | graphics | 未实现 | — |  |
| `makedisplaynames` | graphics | 未实现 | — |  |
| `makehgtform` | graphics | 未实现 | — |  |
| `material` | graphics | 内核命令 | `kernel::material` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `mesh` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/mesh.rs::mesh` |  |
| `meshc` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/meshc.rs::meshc` |  |
| `meshz` | graphics | 未实现 | — |  |
| `middrag` | graphics | 未实现 | — |  |
| `moveaxis` | graphics | 未实现 | — |  |
| `movie` | graphics | 未实现 | — |  |
| `moviein` | graphics | 未实现 | — |  |
| `nebula` | graphics | 未实现 | — |  |
| `newplot` | graphics | 未实现 | — |  |
| `nexttile` | graphics | 未实现 | — |  |
| `num2ruler` | graphics | 未实现 | — |  |
| `objbounds` | graphics | 未实现 | — |  |
| `openfig` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/figure_persistence.rs::openfig` |  |
| `openFigure` | graphics | 未实现 | — |  |
| `opengl` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/opengl.rs::opengl` |  |
| `openTextExtentService` | graphics | 未实现 | — |  |
| `openTextExtentServiceDebug` | graphics | 未实现 | — |  |
| `orderedcolors` | graphics | 未实现 | — |  |
| `orient` | graphics | 未实现 | — |  |
| `pagesetupdlg` | graphics | 未实现 | — |  |
| `pan` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/pan.rs::pan` |  |
| `panInteraction` | graphics | 未实现 | — |  |
| `parallelplot` | graphics | 未实现 | — |  |
| `pareto` | graphics | 未实现 | — |  |
| `parseparams` | graphics | 未实现 | — |  |
| `parseplotapi` | graphics | 未实现 | — |  |
| `parula` | graphics | 内核命令 | `kernel::parula` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `patch` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/patch.rs::patch` |  |
| `pbaspect` | graphics | 未实现 | — |  |
| `pcolor` | graphics | 未实现 | — |  |
| `peaks` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/creation/peaks.rs::peaks` |  |
| `pie` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/pie.rs::pie` |  |
| `pie3` | graphics | 未实现 | — |  |
| `piechart` | graphics | 未实现 | — |  |
| `pink` | graphics | 内核命令 | `kernel::pink` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `plot` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/plot.rs::plot` |  |
| `plot3` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/plot3.rs::plot3` |  |
| `plotbrowser` | graphics | 未实现 | — |  |
| `plotchild` | graphics | 未实现 | — |  |
| `plotdoneevent` | graphics | 未实现 | — |  |
| `plotedit` | graphics | 未实现 | — |  |
| `plotmatrix` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/plotmatrix.rs::plotmatrix` |  |
| `plottoolfunc` | graphics | 未实现 | — |  |
| `plottools` | graphics | 未实现 | — |  |
| `PlottoolsSettings` | graphics | 未实现 | — |  |
| `plotutils` | graphics | 未实现 | — |  |
| `plotyy` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/plotyy.rs::plotyy` |  |
| `polar` | graphics | 未实现 | — |  |
| `polaraxes` | graphics | 未实现 | — |  |
| `polarbubblechart` | graphics | 未实现 | — |  |
| `polarhistogram` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/polarhistogram.rs::polarhistogram` |  |
| `polarplot` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/polarplot.rs::polarplot` |  |
| `polarregion` | graphics | 未实现 | — |  |
| `polarscatter` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/polarscatter.rs::polarscatter` |  |
| `prepdrag` | graphics | 未实现 | — |  |
| `print` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/print.rs::print` |  |
| `printdlg` | graphics | 未实现 | — |  |
| `printjob` | graphics | 未实现 | — |  |
| `printpreview` | graphics | 未实现 | — |  |
| `printtables` | graphics | 未实现 | — |  |
| `printtemplate` | graphics | 未实现 | — |  |
| `prism` | graphics | toolbox-m | `toolbox/graphics_prism/prism.m` | 6 色循环 colormap |
| `propertyeditor` | graphics | 未实现 | — |  |
| `putdowntext` | graphics | 未实现 | — |  |
| `quiver` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/quiver.rs::quiver` |  |
| `quiver3` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/quiver3.rs::quiver3` |  |
| `radiusregion` | graphics | 未实现 | — |  |
| `raincloudplot` | graphics | 未实现 | — |  |
| `rbbox` | graphics | 未实现 | — |  |
| `rectangle` | graphics | 未实现 | — |  |
| `reducepatch` | graphics | 未实现 | — |  |
| `reducevolume` | graphics | 未实现 | — |  |
| `refresh` | graphics | 未实现 | — |  |
| `refreshdata` | graphics | 未实现 | — |  |
| `regionpicker` | graphics | 未实现 | — |  |
| `regionZoomInteraction` | graphics | 未实现 | — |  |
| `removeToolbarExplorationButtons` | graphics | 未实现 | — |  |
| `rendererinfo` | graphics | 未实现 | — |  |
| `reset` | graphics | 未实现 | — |  |
| `resetplotview` | graphics | 未实现 | — |  |
| `rgb2hex` | graphics | 未实现 | — |  |
| `rgbplot` | graphics | 未实现 | — |  |
| `ribbon` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/ribbon.rs::ribbon` |  |
| `rlim` | graphics | 未实现 | — |  |
| `rmappdata` | graphics | 未实现 | — |  |
| `rose` | graphics | 未实现 | — |  |
| `rotate` | graphics | 未实现 | — |  |
| `rotate3d` | graphics | 未实现 | — |  |
| `rotateInteraction` | graphics | 未实现 | — |  |
| `rtickangle` | graphics | 未实现 | — |  |
| `rtickformat` | graphics | 未实现 | — |  |
| `rticklabels` | graphics | 未实现 | — |  |
| `rticks` | graphics | 未实现 | — |  |
| `ruler2num` | graphics | 未实现 | — |  |
| `rulerPanInteraction` | graphics | 未实现 | — |  |
| `savefig` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/figure_persistence.rs::savefig` |  |
| `saveFigure` | graphics | 未实现 | — |  |
| `scatter` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/scatter.rs::scatter` |  |
| `scatter3` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/scatter3.rs::scatter3` |  |
| `scatterhistogram` | graphics | 未实现 | — |  |
| `scribealign` | graphics | 未实现 | — |  |
| `scribeccp` | graphics | 未实现 | — |  |
| `scribeclearmode` | graphics | 未实现 | — |  |
| `scribecursors` | graphics | 未实现 | — |  |
| `scribeeventhandler` | graphics | 未实现 | — |  |
| `scriberestoresavefcns` | graphics | 未实现 | — |  |
| `scribetextdlg` | graphics | 未实现 | — |  |
| `selectobject` | graphics | 未实现 | — |  |
| `semilogx` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/semilogx.rs::semilogx` |  |
| `semilogy` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/semilogy.rs::semilogy` |  |
| `set` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/set.rs::set` |  |
| `setappdata` | graphics | 未实现 | — |  |
| `setprinttemplate` | graphics | 未实现 | — |  |
| `setscribecontextmenu` | graphics | 未实现 | — |  |
| `setscribeobjectdata` | graphics | 未实现 | — |  |
| `setupplotbrowser` | graphics | 未实现 | — |  |
| `sgtitle` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/sgtitle.rs::sgtitle` |  |
| `shading` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/cmds.rs::shading` |  |
| `shg` | graphics | 未实现 | — |  |
| `showplottool` | graphics | 未实现 | — |  |
| `shrinkfaces` | graphics | 未实现 | — |  |
| `sky` | graphics | 未实现 | — |  |
| `slice` | graphics | 未实现 | — |  |
| `smooth3` | graphics | 未实现 | — |  |
| `snaptogrid` | graphics | 未实现 | — |  |
| `specular` | graphics | 未实现 | — |  |
| `sphere` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/sphere.rs::sphere` |  |
| `spinmap` | graphics | 未实现 | — |  |
| `spring` | graphics | 内核命令 | `kernel::spring` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `spy` | graphics | 未实现 | — |  |
| `stackedplot` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/stackedplot.rs::stackedplot` |  |
| `stairs` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/stairs.rs::stairs` |  |
| `startscribeobject` | graphics | 未实现 | — |  |
| `startscribepinning` | graphics | 未实现 | — |  |
| `stem` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/stem.rs::stem` |  |
| `stem3` | graphics | 未实现 | — |  |
| `stream2` | graphics | 未实现 | — |  |
| `stream3` | graphics | 未实现 | — |  |
| `streamline` | graphics | 未实现 | — |  |
| `streamparticles` | graphics | 未实现 | — |  |
| `streamribbon` | graphics | 未实现 | — |  |
| `streamslice` | graphics | 未实现 | — |  |
| `streamtube` | graphics | 未实现 | — |  |
| `subplot` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/subplot.rs::subplot` |  |
| `subtitle` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/subtitle.rs::subtitle` |  |
| `subvolume` | graphics | 未实现 | — |  |
| `summer` | graphics | 内核命令 | `kernel::summer` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `surf` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/surf.rs::surf` |  |
| `surf2patch` | graphics | 未实现 | — |  |
| `surface` | graphics | 未实现 | — |  |
| `surfc` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/surfc.rs::surfc` |  |
| `surfl` | graphics | 未实现 | — |  |
| `surfnorm` | graphics | 未实现 | — |  |
| `swarmchart` | graphics | 未实现 | — |  |
| `swarmchart3` | graphics | 未实现 | — |  |
| `tetramesh` | graphics | 未实现 | — |  |
| `tex` | graphics | 未实现 | — |  |
| `texlabel` | graphics | 未实现 | — |  |
| `text` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/text.rs::text` |  |
| `theme` | graphics | 未实现 | — |  |
| `thetalim` | graphics | 未实现 | — |  |
| `thetaregion` | graphics | 未实现 | — |  |
| `thetatickformat` | graphics | 未实现 | — |  |
| `thetaticklabels` | graphics | 未实现 | — |  |
| `thetaticks` | graphics | 未实现 | — |  |
| `tiledlayout` | graphics | 未实现 | — |  |
| `tilenum` | graphics | 未实现 | — |  |
| `tilerowcol` | graphics | 未实现 | — |  |
| `title` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/title.rs::title` |  |
| `treeplot` | graphics | 未实现 | — |  |
| `trimesh` | graphics | 未实现 | — |  |
| `triplot` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/triplot.rs::triplot` |  |
| `trisurf` | graphics | 未实现 | — |  |
| `turbo` | graphics | 内核命令 | `kernel::turbo` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `uiaxes` | graphics | 未实现 | — |  |
| `uicontextmenu` | graphics | 未实现 | — |  |
| `uicontrol` | graphics | 未实现 | — |  |
| `uimenu` | graphics | 未实现 | — |  |
| `usev6plotapi` | graphics | 未实现 | — |  |
| `validatecolor` | graphics | 未实现 | — |  |
| `vertexpicker` | graphics | 未实现 | — |  |
| `vga` | graphics | 未实现 | — |  |
| `view` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/view.rs::view` |  |
| `viewmtx` | graphics | 未实现 | — |  |
| `violinplot` | graphics | 未实现 | — |  |
| `vissuite` | graphics | 未实现 | — |  |
| `volumebounds` | graphics | 未实现 | — |  |
| `voronoi` | graphics | 未实现 | — |  |
| `waterfall` | graphics | 未实现 | — |  |
| `white` | graphics | 未实现 | — |  |
| `whitebg` | graphics | 未实现 | — |  |
| `winter` | graphics | 内核命令 | `kernel::winter` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `wordcloud` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/wordcloud.rs::wordcloud` |  |
| `xlabel` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/xlabel.rs::xlabel` |  |
| `xlim` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/xlim.rs::xlim` |  |
| `xline` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/xline.rs::xline` |  |
| `xregion` | graphics | 未实现 | — |  |
| `xscale` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/xscale.rs::xscale` |  |
| `xsecondarylabel` | graphics | 未实现 | — |  |
| `xtickangle` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/xtickangle.rs::xtickangle` |  |
| `xtickformat` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/xtickformat.rs::xtickformat` |  |
| `xticklabels` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/xticklabels.rs::xticklabels` |  |
| `xticks` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/xticks.rs::xticks` |  |
| `ylabel` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/ylabel.rs::ylabel` |  |
| `ylim` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/ylim.rs::ylim` |  |
| `yline` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/yline.rs::yline` |  |
| `yregion` | graphics | 未实现 | — |  |
| `yscale` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/yscale.rs::yscale` |  |
| `ysecondarylabel` | graphics | 未实现 | — |  |
| `ytickangle` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/ytickangle.rs::ytickangle` |  |
| `ytickformat` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/ytickformat.rs::ytickformat` |  |
| `yticklabels` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/yticklabels.rs::yticklabels` |  |
| `yticks` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/yticks.rs::yticks` |  |
| `yyaxis` | graphics | 未实现 | — |  |
| `zlabel` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/zlabel.rs::zlabel` |  |
| `zlim` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/zlim.rs::zlim` |  |
| `zoom` | graphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/zoom.rs::zoom` |  |
| `zoomInteraction` | graphics | 未实现 | — |  |
| `zscale` | graphics | 未实现 | — |  |
| `zsecondarylabel` | graphics | 未实现 | — |  |
| `ztickangle` | graphics | 未实现 | — |  |
| `ztickformat` | graphics | 未实现 | — |  |
| `zticklabels` | graphics | 未实现 | — |  |
| `zticks` | graphics | 未实现 | — |  |
| `actxproxy` | guide | 未实现 | — |  |
| `gui_mainfcn` | guide | 未实现 | — |  |
| `guide` | guide | 未实现 | — |  |
| `guidefunc` | guide | 未实现 | — |  |
| `guidemfile` | guide | 未实现 | — |  |
| `guideopts` | guide | 未实现 | — |  |
| `adis16505` | hardware | 未实现 | — |  |
| `adxl345` | hardware | 未实现 | — |  |
| `arduinoExplorer` | hardware | 未实现 | — |  |
| `bmi160` | hardware | 未实现 | — |  |
| `bmp280` | hardware | 未实现 | — |  |
| `bno055` | hardware | 未实现 | — |  |
| `hts221` | hardware | 未实现 | — |  |
| `icm20948` | hardware | 未实现 | — |  |
| `lis3dh` | hardware | 未实现 | — |  |
| `lps22hb` | hardware | 未实现 | — |  |
| `lsm303c` | hardware | 未实现 | — |  |
| `lsm6ds3` | hardware | 未实现 | — |  |
| `lsm6ds3h` | hardware | 未实现 | — |  |
| `lsm6dsl` | hardware | 未实现 | — |  |
| `lsm6dsm` | hardware | 未实现 | — |  |
| `lsm6dso` | hardware | 未实现 | — |  |
| `lsm6dsr` | hardware | 未实现 | — |  |
| `lsm9ds1` | hardware | 未实现 | — |  |
| `mag3110` | hardware | 未实现 | — |  |
| `mma8652` | hardware | 未实现 | — |  |
| `mobiledev` | hardware | 未实现 | — |  |
| `mobiledevlist` | hardware | 未实现 | — |  |
| `mpu6050` | hardware | 未实现 | — |  |
| `mpu9250` | hardware | 未实现 | — |  |
| `raspberryPiResourceMonitor` | hardware | 未实现 | — |  |
| `readMobileSensorData` | hardware | 未实现 | — |  |
| `builddocsearchdb` | helptools | 未实现 | — |  |
| `demo` | helptools | 未实现 | — |  |
| `doc` | helptools | 未实现 | — |  |
| `docsearch` | helptools | 未实现 | — |  |
| `echodemo` | helptools | 未实现 | — |  |
| `help` | helptools | 内核命令 | `crates/tl-toolbox/src/lib.rs::help` | TensorLab 宿主命令（非 m 内置） |
| `helpbrowser` | helptools | 未实现 | — |  |
| `helpdesk` | helptools | 未实现 | — |  |
| `helpwin` | helptools | 未实现 | — |  |
| `info` | helptools | 未实现 | — |  |
| `lookfor` | helptools | 未实现 | — |  |
| `openExample` | helptools | 未实现 | — |  |
| `patchdemoxmlfile` | helptools | 未实现 | — |  |
| `support` | helptools | 未实现 | — |  |
| `web` | helptools | 未实现 | — |  |
| `whatsnew` | helptools | 未实现 | — |  |
| `evalMatlabColon` | helptools_js | 未实现 | — |  |
| `htmlviewer` | htmlviewer | 未实现 | — |  |
| `checkOneDriveFileAvailability` | images | toolbox-m | `toolbox/images_checkOneDriveFileAvailability/checkOneDriveFileAvailability.m` | 等价 isfile（文件→1；目录/缺失/通配符→0）；非文本输入返回 logical 0 |
| `cmap2gray` | images | toolbox-m | `toolbox/images_cmap2gray/cmap2gray.m` |  |
| `getrangefromclass` | images | toolbox-m | `toolbox/images_getrangefromclass/getrangefromclass.m` |  |
| `hsv2rgb` | images | 内核命令 | `runmat-runtime-0.6.2:src/builtins/image/color/hsv2rgb.rs::hsv2rgb` |  |
| `im2double` | images | 内核命令 | `runmat-runtime-0.6.2:src/builtins/image/color/im2double.rs::im2double` |  |
| `im2gray` | images | toolbox-m | `toolbox/images_im2gray/im2gray.m` |  |
| `imresize` | images | toolbox-m | `toolbox/image/imresize.m` | 运行时命中来自安装目录 `toolbox/` 副本（`which` 解析到 `F:\软件开发\TensorLab\toolbox\…`），内核注册宏未定位 → 按仓库事实记 `toolbox-m` |
| `imshow` | images | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/imshow.rs::imshow` |  |
| `imtile` | images | toolbox-m | `toolbox/images_imtile/imtile.m` | 2-D 同尺寸同类拼接；默认网格 round(sqrt(n))×ceil(n/rows)；支持 GridSize/BorderSize；gap：异尺寸/混类/RGB/BackgroundColor |
| `isdicom` | images | toolbox-m | `toolbox/images_isdicom/isdicom.m` |  |
| `isdpx` | images | toolbox-m | `toolbox/images_isdpx/isdpx.m` |  |
| `isnitf` | images | toolbox-m | `toolbox/images_isnitf/isnitf.m` | NITF 魔数 + 版本 + 文件 ≥354 字节 |
| `rgb2gray` | images | 内核命令 | `runmat-runtime-0.6.2:src/builtins/image/color/rgb2gray.rs::rgb2gray` |  |
| `rgb2hsv` | images | 内核命令 | `runmat-runtime-0.6.2:src/builtins/image/color/rgb2hsv.rs::rgb2hsv` |  |
| `cmunique` | images_nongraphics | 未实现 | — |  |
| `dither` | images_nongraphics | toolbox-m | `toolbox/ml_images_nongraphics_dither/dither.m` | Floyd-Steinberg；返回 0/1 数值 |
| `ind2rgb` | images_nongraphics | 内核命令 | `runmat-runtime-0.6.2:src/builtins/image/color/ind2rgb.rs::ind2rgb` |  |
| `rgb2ind` | images_nongraphics | 未实现 | — |  |
| `initializeMetadataStruct` | imagesci_utils | 未实现 | — |  |
| `indentcode` | indentcode | 未实现 | — |  |
| `deal` | indexing | 内核命令 | `runmat-runtime-0.6.2:src/builtins/common/deal.rs::deal` |  |
| `listLength` | indexing | 未实现 | — | 仅在索引上下文有效（需 IndexingOperation），gap |
| `substruct` | indexing | toolbox-m | `toolbox/ml_indexing_substruct/substruct.m` |  |
| `arrayDatastore` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/constructors.rs::arrayDatastore` |  |
| `copyfile` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/copyfile.rs::copyfile` |  |
| `createSymbolicLink` | io | 未实现 | — |  |
| `csvread` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/tabular/csvread.rs::csvread` |  |
| `csvwrite` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/tabular/csvwrite.rs::csvwrite` |  |
| `datastore` | io | 未实现 | — |  |
| `delete` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/delete.rs::delete` |  |
| `delimitedTextImportOptions` | io | 未实现 | — |  |
| `detectImportOptions` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/io.rs::detectImportOptions` |  |
| `dir` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/dir.rs::dir` |  |
| `dlmread` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/tabular/dlmread.rs::dlmread` |  |
| `dlmwrite` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/tabular/dlmwrite.rs::dlmwrite` |  |
| `fclose` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/filetext/fclose.rs::fclose` | 内核命中但需 RunMat 兼容开关：fclose: fclose() close-all syntax is a RunMat extension; ena |
| `feof` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/filetext/feof.rs::feof` |  |
| `ferror` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/filetext/seek.rs::ferror` |  |
| `fgetl` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/filetext/fgetl.rs::fgetl` |  |
| `fgets` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/filetext/fgets.rs::fgets` |  |
| `fileDatastore` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/constructors.rs::fileDatastore` |  |
| `fileparts` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/compat.rs::fileparts` |  |
| `filePermissions` | io | 未实现 | — |  |
| `fileread` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/filetext/fileread.rs::fileread` |  |
| `filesep` | io | toolbox-m | `toolbox/ml_io_filesep/filesep.m` | Windows '\' |
| `fixedWidthImportOptions` | io | 未实现 | — |  |
| `fopen` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/filetext/fopen.rs::fopen` | 内核命中但需 RunMat 兼容开关：fopen: legacy fopen no-argument and 'all' listing forms are  |
| `fprintf` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/filetext/fprintf.rs::fprintf` |  |
| `fread` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/filetext/fread.rs::fread` |  |
| `frewind` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/filetext/frewind.rs::frewind` |  |
| `fscanf` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/filetext/scan.rs::fscanf` |  |
| `fseek` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/filetext/seek.rs::fseek` |  |
| `ftell` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/filetext/seek.rs::ftell` |  |
| `ftp` | io | 未实现 | — |  |
| `fullfile` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/fullfile.rs::fullfile` |  |
| `fwrite` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/filetext/fwrite.rs::fwrite` |  |
| `gunzip` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/archive/gzip.rs::gunzip` |  |
| `gzip` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/archive/gzip.rs::gzip` |  |
| `htmlImportOptions` | io | 未实现 | — |  |
| `imageDatastore` | io | 未实现 | — |  |
| `isdir` | io | toolbox-m | `toolbox/ml_io_isdir/isdir.m` | 包装 isfolder |
| `isfile` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/compat.rs::isfile` |  |
| `isfilePathInclusive` | io | toolbox-m | `toolbox/iofun_isfilePathInclusive/isfilePathInclusive.m` | 单参，等价 isfile（文件→1；目录/缺失/通配符→0） |
| `isfolder` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/compat.rs::isfolder` |  |
| `isSymbolicLink` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/host.rs::isSymbolicLink` | `symlink_metadata` + `is_symlink`；普通文件/目录/缺失→false |
| `jsonImportOptions` | io | 未实现 | — |  |
| `ls` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/ls.rs::ls` |  |
| `memmap_data_handle_holder` | io | 未实现 | — |  |
| `memmapfile` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/compat.rs::memmapfile` |  |
| `mkdir` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/mkdir.rs::mkdir` |  |
| `movefile` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/movefile.rs::movefile` |  |
| `openedFiles` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/filetext/opened.rs::openedFiles` |  |
| `parquetDatastore` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/constructors.rs::parquetDatastore` |  |
| `parquetinfo` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/io.rs::parquetinfo` |  |
| `parquetread` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/io.rs::parquetread` |  |
| `parquetwrite` | io | 未实现 | — |  |
| `pathsep` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/compat.rs::pathsep` |  |
| `readcell` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/io.rs::readcell` |  |
| `readdictionary` | io | 未实现 | — |  |
| `readlines` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/filetext/lines.rs::readlines` |  |
| `readmatrix` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/tabular/readmatrix.rs::readmatrix` |  |
| `readstruct` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/xml.rs::readstruct` |  |
| `readtable` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/io.rs::readtable` |  |
| `readtimetable` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/timetable.rs::readtimetable` |  |
| `readvars` | io | toolbox-m | `toolbox/io_readvars/readvars.m` | 逗号/空白自动分隔、跳过非数值表头；数值列→double 列、文本列→cell；单输出取首列 |
| `recycle` | io | 未实现 | — |  |
| `rmdir` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/rmdir.rs::rmdir` |  |
| `rowfilter` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/constructors.rs::rowfilter` |  |
| `sftp` | io | 未实现 | — |  |
| `spreadsheetDatastore` | io | 未实现 | — |  |
| `spreadsheetImportOptions` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/io.rs::spreadsheetImportOptions` |  |
| `tabularTextDatastore` | io | 未实现 | — |  |
| `tar` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/archive/tarwrite.rs::tar` |  |
| `tempdir` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/tempdir.rs::tempdir` |  |
| `tempname` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/tempname.rs::tempname` |  |
| `textread` | io | toolbox-m | `toolbox/io_textread/textread.m` | legacy 文本读：空白/自定义分隔符、headerlines、N 限行 |
| `untar` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/archive/tarwrite.rs::untar` |  |
| `unzip` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/archive/unzip.rs::unzip` |  |
| `what` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/compat.rs::what` |  |
| `wordDocumentImportOptions` | io | 未实现 | — |  |
| `writecell` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/tabular/writecell.rs::writecell` |  |
| `writedictionary` | io | 未实现 | — |  |
| `writelines` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/filetext/lines.rs::writelines` |  |
| `writematrix` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/tabular/writematrix.rs::writematrix` |  |
| `writestruct` | io | toolbox-m | `toolbox/io_writestruct/writestruct.m` | XML 输出与 R2026a 逐字节一致；字段按创建顺序、向量逐元素、空数值省略、空 struct 自闭合；gap：JSON/struct 数组 |
| `writetable` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/io.rs::writetable` |  |
| `writetimetable` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/io.rs::writetimetable` |  |
| `xlsfinfo` | io | 未实现 | — |  |
| `xlsread` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/tabular/xlsread.rs::xlsread` |  |
| `xlswrite` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/tabular/xlswrite.rs::xlswrite` |  |
| `xmlImportOptions` | io | 未实现 | — |  |
| `zip` | io | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/archive/zipwrite.rs::zip` |  |
| `callSoapService` | iofun | 未实现 | — |  |
| `clc` | iofun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/clc.rs::clc` |  |
| `createClassFromWsdl` | iofun | 未实现 | — |  |
| `createSoapMessage` | iofun | 未实现 | — |  |
| `daqread` | iofun | 未实现 | — |  |
| `deployprefdir` | iofun | 未实现 | — |  |
| `filemarker` | iofun | toolbox-m | `toolbox/ml_iofun_filemarker/filemarker.m` |  |
| `home` | iofun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/host.rs::home` | sink no-op（不发射清屏事件，避免清空已回放的控制台输出）；带参报 maxrhs |
| `importdata` | iofun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/importdata.rs::importdata` |  |
| `matfile` | iofun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/mat/matfile.rs::matfile` |  |
| `matfinfo` | iofun | toolbox-m | `toolbox/iofun_matfinfo/matfinfo.m` | 校验 128 字节 MAT 头（签名 + 版本 0x0100/0x0200 + 端序 'IM'/'MI'）返回 'MAT-file'，否则空 char |
| `matlabroot` | iofun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/compat.rs::matlabroot` |  |
| `parseSoapResponse` | iofun | 未实现 | — |  |
| `partialpath` | iofun | 未实现 | — |  |
| `prefdir` | iofun | toolbox-m | `toolbox/iofun_prefdir/prefdir.m` | 返回并确保存在 TensorLab 偏好目录（tempdir 下）；路径与 MATLAB 版本化目录不同 |
| `sendmail` | iofun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/http/compat.rs::sendmail` |  |
| `textscan` | iofun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/textscan.rs::textscan` |  |
| `urlread` | iofun | 未实现 | — |  |
| `urlwrite` | iofun | 未实现 | — |  |
| `thingSpeakRead` | iot | 未实现 | — |  |
| `thingSpeakWrite` | iot | 未实现 | — |  |
| `arguments` | lang | 未实现 | — | MATLAB 侧为脚本（实测 `MATLAB:scriptNotAFunction`），不可作为函数调用 |
| `assert` | lang | 内核命令 | `runmat-runtime-0.6.2:src/builtins/diagnostics/assert.rs::assert` |  |
| `assignin` | lang | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/dynamic_workspace.rs::assignin` |  |
| `break` | lang | 未实现 | — | 语法关键字：MATLAB 侧仅为 help 索引文件，不可作为函数调用 |
| `builtin` | lang | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/builtin.rs::builtin` |  |
| `case` | lang | 未实现 | — | 语法关键字：MATLAB 侧仅为 help 索引文件，不可作为函数调用 |
| `catch` | lang | 未实现 | — | 语法关键字：MATLAB 侧仅为 help 索引文件，不可作为函数调用 |
| `checkSyntacticWarnings` | lang | 未实现 | — | 内部函数：R2026a 以输出调用报 `MATLAB:TooManyOutputs`，控制台信息不可数值对比 |
| `classdef` | lang | 未实现 | — | 语法关键字：MATLAB 侧仅为 help 索引文件，不可作为函数调用 |
| `clearAllMemoizedCaches` | lang | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/memoize.rs::clearAllMemoizedCaches` |  |
| `continue` | lang | 未实现 | — | 语法关键字：MATLAB 侧仅为 help 索引文件，不可作为函数调用 |
| `details` | lang | 未实现 | — | 显示函数：R2026a 以输出调用报 `MATLAB:TooManyOutputs`，控制台信息不可数值对比 |
| `disp` | lang | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/disp.rs::disp` |  |
| `display` | lang | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/display.rs::display` |  |
| `doclink` | lang | 未实现 | — |  |
| `else` | lang | 未实现 | — | 语法关键字：MATLAB 侧仅为 help 索引文件，不可作为函数调用 |
| `elseif` | lang | 未实现 | — | 语法关键字：MATLAB 侧仅为 help 索引文件，不可作为函数调用 |
| `end` | lang | 未实现 | — | 语法关键字：MATLAB 侧仅为 help 索引文件，不可作为函数调用 |
| `error` | lang | 内核命令 | `runmat-runtime-0.6.2:src/builtins/diagnostics/error.rs::error` |  |
| `eval` | lang | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/dynamic_workspace.rs::eval` |  |
| `evalc` | lang | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/dynamic_workspace.rs::evalc` |  |
| `evalin` | lang | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/dynamic_workspace.rs::evalin` |  |
| `exist` | lang | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/exist.rs::exist` |  |
| `feval` | lang | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/feval.rs::feval` |  |
| `for` | lang | 未实现 | — | 语法关键字：MATLAB 侧仅为 help 索引文件，不可作为函数调用 |
| `genvarname` | lang | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/core/genvarname.rs::genvarname` |  |
| `global` | lang | 未实现 | — | 语法关键字：MATLAB 侧仅为 help 索引文件，不可作为函数调用 |
| `if` | lang | 未实现 | — | 语法关键字：MATLAB 侧仅为 help 索引文件，不可作为函数调用 |
| `input` | lang | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/input.rs::input` | 内核命中但需 RunMat 兼容开关：input: input() with RunMat's default prompt is a RunMat exte |
| `inputname` | lang | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/inputname.rs::inputname` |  |
| `iskeyword` | lang | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/identifiers.rs::iskeyword` |  |
| `isprop` | lang | toolbox-m | `toolbox/ml_lang_isprop/isprop.m` |  |
| `isvarname` | lang | 内核命令 | `runmat-runtime-0.6.2:src/builtins/common/validation.rs::isvarname` |  |
| `javachk` | lang | 未实现 | — |  |
| `keyboard` | lang | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/debugging.rs::keyboard` |  |
| `lasterr` | lang | toolbox-m | `toolbox/ml_lang_lasterr/lasterr.m` |  |
| `lasterror` | lang | toolbox-m | `toolbox/ml_lang_lasterror/lasterror.m` |  |
| `lastwarn` | lang | toolbox-m | `toolbox/ml_lang_lastwarn/lastwarn.m` |  |
> **【`:1778` 订正 · 紧贴原行（2026-12-11 03:30 platform-eng）】** 本行路径栏原文 `toolbox/ml_lang_lastwarn/lastwarn.m` **已不是当前实现**：该 m 于 **2026-12-11T03:18:36 曾改名停用、又于 03:28 回退**（回退后 592 B / LF 18 / CR 0 / `00A09A3E9EF282D53BAD7C22DB92970FB2C179E13809E3A23512B86078BEBF47`，mtime 仍 2026-11-22T16:02:14.542 ⇒ 与停用前逐字节相同）；**最终实现态将以 runtime builtin `runmat-runtime-0.6.2:src/builtins/diagnostics/lastwarn.rs::lastwarn` 承接**，以 `TL-L2-L7-LASTWARN-WIRE` 结单为准。**判定纪律**：结单前，本行既不能读作「走 m」，也不能读作「已由 builtin 生效」；原行按 R8 保留不改。
| `lists` | lang | 未实现 | — | MATLAB 侧为脚本（实测 `MATLAB:scriptNotAFunction`），不可作为函数调用 |
| `localfunctions` | lang | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/localfunctions.rs::localfunctions` |  |
| `memoize` | lang | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/memoize.rs::memoize` |  |
| `message` | lang | 未实现 | — | 需有效消息标识符，返回 message 对象（不可数值对比；实测 `message('x')` 报 `MATLAB:builtins:InvalidMessageID`） |
| `metafunction` | lang | 未实现 | — |  |
| `mfilename` | lang | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/mfilename.rs::mfilename` |  |
| `mislocked` | lang | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/debugging.rs::mislocked` |  |
| `mlock` | lang | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/debugging.rs::mlock` |  |
| `munlock` | lang | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/debugging.rs::munlock` |  |
| `nargchk` | lang | toolbox-m | `toolbox/ml_lang_nargchk/nargchk.m` |  |
| `nargin` | lang | 内核命令 | `kernel::nargin` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m）；VM intrinsic：**仅函数体内可用**（脚本层 `str2func` 报 Undefined function；实测 function 内 `nargin=2 nargout=0`） |
| `narginchk` | lang | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/arity_check.rs::narginchk` |  |
| `nargout` | lang | 内核命令 | `kernel::nargout` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m）；VM intrinsic：**仅函数体内可用**（脚本层 `str2func` 报 Undefined function；实测 function 内 `nargin=2 nargout=0`） |
| `nargoutchk` | lang | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/arity_check.rs::nargoutchk` |  |
| `onCleanup` | lang | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/on_cleanup.rs::onCleanup` |  |
| `otherwise` | lang | 未实现 | — | 语法关键字：MATLAB 侧仅为 help 索引文件，不可作为函数调用 |
| `parallel_function` | lang | 未实现 | — |  |
| `ParallelException` | lang | 未实现 | — |  |
| `parfor` | lang | 未实现 | — | 语法关键字：MATLAB 侧仅为 help 索引文件，不可作为函数调用 |
| `persistent` | lang | 未实现 | — | 语法关键字：MATLAB 侧仅为 help 索引文件，不可作为函数调用 |
| `precedence` | lang | 未实现 | — | MATLAB 侧为脚本（实测 `MATLAB:scriptNotAFunction`），不可作为函数调用 |
| `rethrow` | lang | 内核命令 | `runmat-runtime-0.6.2:src/builtins/diagnostics/rethrow.rs::rethrow` |  |
| `return` | lang | 未实现 | — | 语法关键字：MATLAB 侧仅为 help 索引文件，不可作为函数调用 |
| `run` | lang | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/run.rs::run` |  |
| `script` | lang | 未实现 | — |  |
| `spmd_feval` | lang | 未实现 | — |  |
| `switch` | lang | 未实现 | — | 语法关键字：MATLAB 侧仅为 help 索引文件，不可作为函数调用 |
| `try` | lang | 未实现 | — | 语法关键字：MATLAB 侧仅为 help 索引文件，不可作为函数调用 |
| `validateattributes` | lang | toolbox-m | `toolbox/ml_lang_validateattributes/validateattributes.m` |  |
| `validatestring` | lang | toolbox-m | `toolbox/ml_lang_validatestring/validatestring.m` |  |
| `warning` | lang | 内核命令 | `runmat-runtime-0.6.2:src/builtins/diagnostics/warning.rs::warning` |  |
| `while` | lang | 未实现 | — | 语法关键字：MATLAB 侧仅为 help 索引文件，不可作为函数调用 |
| `gcmr` | mapreduceio | 未实现 | — |  |
| `mapreduce` | mapreduceio | 未实现 | — |  |
| `mapreducer` | mapreduceio | 未实现 | — |  |
| `balance` | matfun | toolbox-m | `toolbox/ml_matfun_balance/balance.m` |  |
| `bandwidth` | matfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/structure/bandwidth.rs::bandwidth` |  |
| `cdf2rdf` | matfun | toolbox-m | `toolbox/ml_matfun_cdf2rdf/cdf2rdf.m` |  |
| `chol` | matfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/factor/chol.rs::chol` |  |
| `cholupdate` | matfun | toolbox-m | `toolbox/ml_matfun_cholupdate/cholupdate.m` |  |
| `cond` | matfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/solve/cond.rs::cond` |  |
| `condeig` | matfun | toolbox-m | `toolbox/ml_matfun_condeig/condeig.m` |  |
| `condest` | matfun | toolbox-m | `toolbox/ml_matfun_condest/condest.m` |  |
| `decomposition` | matfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/factor/decomposition.rs::decomposition` |  |
| `det` | matfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/solve/det.rs::det` |  |
| `eig` | matfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/factor/eig.rs::eig` |  |
| `expm` | matfun | toolbox-m | `toolbox/ml_matfun_expm/expm.m` |  |
| `expmv` | matfun | toolbox-m | `toolbox/ml_matfun_expmv/expmv.m` |  |
| `funm` | matfun | toolbox-m | `toolbox/ml_matfun_funm/funm.m` |  |
| `gsvd` | matfun | toolbox-m | `toolbox/ml_matfun_gsvd/gsvd.m` |  |
| `hess` | matfun | toolbox-m | `toolbox/ml_matfun_hess/hess.m` |  |
| `inv` | matfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/solve/inv.rs::inv` |  |
| `isbanded` | matfun | toolbox-m | `toolbox/ml_matfun_isbanded/isbanded.m` |  |
| `isdiag` | matfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/structure/diagonal_triangular.rs::isdiag` |  |
| `ishermitian` | matfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/structure/ishermitian.rs::ishermitian` |  |
| `issymmetric` | matfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/structure/issymmetric.rs::issymmetric` |  |
| `istril` | matfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/structure/diagonal_triangular.rs::istril` |  |
| `istriu` | matfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/structure/diagonal_triangular.rs::istriu` |  |
| `ldl` | matfun | toolbox-m | `toolbox/ml_matfun_ldl/ldl.m` |  |
| `linsolve` | matfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/solve/linsolve.rs::linsolve` |  |
| `logm` | matfun | toolbox-m | `toolbox/ml_matfun_logm/logm.m` |  |
| `lscov` | matfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/stats/ml/lscov.rs::lscov` |  |
| `lsqminnorm` | matfun | toolbox-m | `toolbox/ml_matfun_lsqminnorm/lsqminnorm.m` |  |
| `lu` | matfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/factor/lu.rs::lu` |  |
| `mpower` | matfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/ops/mpower.rs::mpower` |  |
| `norm` | matfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/solve/norm.rs::norm` |  |
| `normest` | matfun | toolbox-m | `toolbox/ml_matfun_normest/normest.m` |  |
| `normest1` | matfun | toolbox-m | `toolbox/ml_matfun_normest1/normest1.m` |  |
| `null` | matfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/solve/null.rs::null` |  |
| `ordeig` | matfun | toolbox-m | `toolbox/ml_matfun_ordeig/ordeig.m` |  |
| `ordqz` | matfun | toolbox-m | `toolbox/ml_matfun_ordqz/ordqz.m` |  |
| `ordschur` | matfun | toolbox-m | `toolbox/ml_matfun_ordschur/ordschur.m` |  |
| `orth` | matfun | toolbox-m | `toolbox/ml_matfun_orth/orth.m` |  |
| `pageeig` | matfun | toolbox-m | `toolbox/ml_matfun_pageeig/pageeig.m` |  |
| `pageinv` | matfun | toolbox-m | `toolbox/ml_matfun_pageinv/pageinv.m` |  |
| `pagelsqminnorm` | matfun | toolbox-m | `toolbox/ml_matfun_pagelsqminnorm/pagelsqminnorm.m` |  |
| `pagenorm` | matfun | toolbox-m | `toolbox/ml_matfun_pagenorm/pagenorm.m` |  |
| `pagepinv` | matfun | toolbox-m | `toolbox/ml_matfun_pagepinv/pagepinv.m` |  |
| `pagesvd` | matfun | toolbox-m | `toolbox/ml_matfun_pagesvd/pagesvd.m` |  |
| `pinv` | matfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/solve/pinv.rs::pinv` |  |
| `planerot` | matfun | toolbox-m | `toolbox/ml_matfun_planerot/planerot.m` |  |
| `polyeig` | matfun | toolbox-m | `toolbox/ml_matfun_polyeig/polyeig.m` |  |
| `qr` | matfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/factor/qr.rs::qr` |  |
| `qrdelete` | matfun | toolbox-m | `toolbox/ml_matfun_qrdelete/qrdelete.m` |  |
| `qrinsert` | matfun | toolbox-m | `toolbox/ml_matfun_qrinsert/qrinsert.m` |  |
| `qrupdate` | matfun | toolbox-m | `toolbox/ml_matfun_qrupdate/qrupdate.m` |  |
| `qz` | matfun | toolbox-m | `toolbox/ml_matfun_qz/qz.m` |  |
| `rank` | matfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/solve/rank.rs::rank` |  |
| `rcond` | matfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/solve/rcond.rs::rcond` |  |
| `rref` | matfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/solve/rref.rs::rref` |  |
| `rsf2csf` | matfun | toolbox-m | `toolbox/ml_matfun_rsf2csf/rsf2csf.m` |  |
| `schur` | matfun | toolbox-m | `toolbox/ml_matfun_schur/schur.m` |  |
| `sqrtm` | matfun | toolbox-m | `toolbox/ml_matfun_sqrtm/sqrtm.m` |  |
| `svd` | matfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/factor/svd.rs::svd` |  |
| `svdappend` | matfun | toolbox-m | `toolbox/ml_matfun_svdappend/svdappend.m` |  |
| `sylvester` | matfun | toolbox-m | `toolbox/ml_matfun_sylvester/sylvester.m` |  |
| `trace` | matfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/ops/trace.rs::trace` |  |
| `vecnorm` | matfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/solve/vecnorm.rs::vecnorm` |  |
| `mustBeBetween` | mathvalidator | toolbox-m | `toolbox/ml_mathvalidator_mustBeBetween/mustBeBetween.m` | 无返回校验器；参数名形式 gap |
| `mustBeColumn` | mathvalidator | 内核命令 | `kernel::mustBeColumn` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `mustBeFinite` | mathvalidator | 内核命令 | `kernel::mustBeFinite` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `mustBeFloat` | mathvalidator | 内核命令 | `kernel::mustBeFloat` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `mustBeGreaterThan` | mathvalidator | 内核命令 | `kernel::mustBeGreaterThan` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `mustBeGreaterThanOrEqual` | mathvalidator | 内核命令 | `kernel::mustBeGreaterThanOrEqual` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `mustBeInRange` | mathvalidator | 内核命令 | `kernel::mustBeInRange` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `mustBeInteger` | mathvalidator | 内核命令 | `kernel::mustBeInteger` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `mustBeLessThan` | mathvalidator | 内核命令 | `kernel::mustBeLessThan` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `mustBeLessThanOrEqual` | mathvalidator | 内核命令 | `kernel::mustBeLessThanOrEqual` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `mustBeMatrix` | mathvalidator | toolbox-m | `toolbox/ml_mathvalidator_mustBeMatrix/mustBeMatrix.m` |  |
| `mustBeMember` | mathvalidator | 内核命令 | `kernel::mustBeMember` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `mustBeNegative` | mathvalidator | 内核命令 | `kernel::mustBeNegative` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `mustBeNonempty` | mathvalidator | 内核命令 | `kernel::mustBeNonempty` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `mustBeNonmissing` | mathvalidator | 内核命令 | `kernel::mustBeNonmissing` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `mustBeNonNan` | mathvalidator | 内核命令 | `kernel::mustBeNonNan` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `mustBeNonnegative` | mathvalidator | 内核命令 | `kernel::mustBeNonnegative` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `mustBeNonpositive` | mathvalidator | 内核命令 | `kernel::mustBeNonpositive` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `mustBeNonsparse` | mathvalidator | 内核命令 | `kernel::mustBeNonsparse` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `mustBeNonzero` | mathvalidator | 内核命令 | `kernel::mustBeNonzero` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `mustBeNumeric` | mathvalidator | 内核命令 | `kernel::mustBeNumeric` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `mustBeNumericOrLogical` | mathvalidator | 内核命令 | `kernel::mustBeNumericOrLogical` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `mustBePositive` | mathvalidator | 内核命令 | `kernel::mustBePositive` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `mustBeReal` | mathvalidator | 内核命令 | `kernel::mustBeReal` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `mustBeRow` | mathvalidator | toolbox-m | `toolbox/ml_mathvalidator_mustBeRow/mustBeRow.m` |  |
| `mustBeScalarOrEmpty` | mathvalidator | 内核命令 | `kernel::mustBeScalarOrEmpty` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `mustBeSorted` | mathvalidator | toolbox-m | `toolbox/ml_mathvalidator_mustBeSorted/mustBeSorted.m` | 仅升序；方向/参数名形式 gap |
| `mustBeSparse` | mathvalidator | 内核命令 | `kernel::mustBeSparse` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `mustBeVector` | mathvalidator | 内核命令 | `kernel::mustBeVector` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `imfinfo` | matlab_im | 内核命令 | `runmat-runtime-0.6.2:src/builtins/image/imfinfo.rs::imfinfo` |  |
| `imformats` | matlab_im | 未实现 | — |  |
| `imread` | matlab_im | 内核命令 | `runmat-runtime-0.6.2:src/builtins/image/imread.rs::imread` |  |
| `imwrite` | matlab_im | 内核命令 | `runmat-runtime-0.6.2:src/builtins/image/imwrite.rs::imwrite` |  |
| `multibandread` | matlab_im | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/multiband.rs::multibandread` |  |
| `multibandwrite` | matlab_im | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/multiband.rs::multibandwrite` |  |
| `Tiff` | matlab_images | 未实现 | — |  |
| `cdfepoch` | matlab_sci | 未实现 | — | **阻塞（对象语义）**：R2026a 的 `cdfepoch` 返回 cdfepoch 对象（非数值，`num2str` 直接报 nonNumericInput），需库类 classdef；CDF-3.9.1 记录结构 + 往返夹具亦未实现 |
| `cdfinfo` | matlab_sci | 未实现 | — | **阻塞**：CDF-3.9.1 二进制记录（VDR/AEDR/维度/属性/编码）读写器未实现；MATLAB 侧夹具可生成（`cdfwrite('C:/temp/x.cdf',…)` 已验证），但需完整 CDF 记录层 |
| `cdfread` | matlab_sci | 未实现 | — | 同 cdfinfo：需 CDF-3.9.1 解析器；且返回 cell 列，白盒对比需 cell 比较支持 |
| `cdfwrite` | matlab_sci | 未实现 | — | 同 cdfinfo：需 CDF-3.9.1 写入器（header 双遍布局、稀疏记录、校验和多版本） |
| `fitsdisp` | matlab_sci | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/fits.rs::fitsdisp` |  |
| `fitsinfo` | matlab_sci | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/fits.rs::fitsinfo` |  |
| `fitsread` | matlab_sci | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/fits.rs::fitsread` |  |
| `fitswrite` | matlab_sci | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/fits.rs::fitswrite` |  |
| `h5create` | matlab_sci | toolbox-m | `toolbox/ml_matlab_sci_h5create/h5create.m` | m 层经 H5WRITE 物化零/填充数组；Datatype 数值类 + FillValue；chunk/压缩/string 为 gap |
| `h5disp` | matlab_sci | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/hdf5.rs::h5disp` |  |
| `h5info` | matlab_sci | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/hdf5.rs::h5info` |  |
| `h5read` | matlab_sci | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/hdf5.rs::h5read` |  |
| `h5readatt` | matlab_sci | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/hdf5.rs::h5readatt` |  |
| `h5write` | matlab_sci | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/hdf5.rs::h5write` |  |
| `h5writeatt` | matlab_sci | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/hdf5.rs::h5writeatt` |  |
| `hdf` | matlab_sci | 未实现 | — |  |
| `hdf5` | matlab_sci | 未实现 | — |  |
| `hdf5info` | matlab_sci | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/hdf5.rs::hdf5info` |  |
| `hdf5read` | matlab_sci | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/hdf5.rs::hdf5read` |  |
| `hdf5write` | matlab_sci | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/hdf5.rs::hdf5write` |  |
| `hdfan` | matlab_sci | 未实现 | — |  |
| `hdfdf24` | matlab_sci | 未实现 | — |  |
| `hdfdfr8` | matlab_sci | 未实现 | — |  |
| `hdfh` | matlab_sci | 未实现 | — |  |
| `hdfhd` | matlab_sci | 未实现 | — |  |
| `hdfhe` | matlab_sci | 未实现 | — |  |
| `hdfhx` | matlab_sci | 未实现 | — |  |
| `hdfinfo` | matlab_sci | 未实现 | — | HDF 二进制格式 I/O，C 类/gap |
| `hdfml` | matlab_sci | 未实现 | — |  |
| `hdfpt` | matlab_sci | 未实现 | — |  |
| `hdfread` | matlab_sci | 未实现 | — | HDF 二进制格式 I/O，C 类/gap |
| `hdfv` | matlab_sci | 未实现 | — |  |
| `hdfvf` | matlab_sci | 未实现 | — |  |
| `hdfvh` | matlab_sci | 未实现 | — |  |
| `hdfvs` | matlab_sci | 未实现 | — |  |
| `nccreate` | matlab_sci | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/netcdf.rs::nccreate` |  |
| `ncdisp` | matlab_sci | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/netcdf.rs::ncdisp` |  |
| `ncinfo` | matlab_sci | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/netcdf.rs::ncinfo` |  |
| `ncread` | matlab_sci | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/netcdf.rs::ncread` |  |
| `ncreadatt` | matlab_sci | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/netcdf.rs::ncreadatt` |  |
| `ncwrite` | matlab_sci | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/netcdf.rs::ncwrite` |  |
| `ncwriteatt` | matlab_sci | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/netcdf.rs::ncwriteatt` |  |
| `ncwriteschema` | matlab_sci | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/netcdf.rs::ncwriteschema` |  |
| `mpmAddRepository` | mpm | 未实现 | — |  |
| `mpmcreate` | mpm | 未实现 | — |  |
| `mpminstall` | mpm | 未实现 | — |  |
| `mpmlist` | mpm | 未实现 | — |  |
| `mpmListRepositories` | mpm | 未实现 | — |  |
| `mpmRemoveRepository` | mpm | 未实现 | — |  |
| `mpmsearch` | mpm | 未实现 | — |  |
| `mpmuninstall` | mpm | 未实现 | — |  |
| `echotcpip` | networklib | 未实现 | — |  |
| `tcpclient` | networklib | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/net/tcpclient.rs::tcpclient` |  |
| `tcpclientfind` | networklib | 未实现 | — |  |
| `tcpipExplorer` | networklib | 未实现 | — |  |
| `all` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/reduction/all.rs::all` |  |
| `allunique` | ops | toolbox-m | `toolbox/ml_ops_allunique/allunique.m` |  |
| `and` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/logical/bit/and.rs::and` |  |
| `any` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/reduction/any.rs::any` |  |
| `bitand` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/logical/bit/integer.rs::bitand` |  |
| `bitcmp` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/logical/bit/integer.rs::bitcmp` |  |
| `bitget` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/logical/bit/integer.rs::bitget` |  |
| `bitor` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/logical/bit/integer.rs::bitor` |  |
| `bitset` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/logical/bit/integer.rs::bitset` |  |
| `bitshift` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/logical/bit/integer.rs::bitshift` |  |
| `bitxor` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/logical/bit/integer.rs::bitxor` |  |
| `colon` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/creation/colon.rs::colon` |  |
| `ctranspose` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/ops/ctranspose.rs::ctranspose` |  |
| `eq` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/logical/rel/eq.rs::eq` |  |
| `ge` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/logical/rel/ge.rs::ge` |  |
| `gt` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/logical/rel/gt.rs::gt` |  |
| `horzcat` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/shape/horzcat.rs::horzcat` |  |
| `idivide` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/logical/bit/integer.rs::idivide` |  |
| `intersect` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/sorting_sets/intersect.rs::intersect` |  |
| `isapprox` | ops | toolbox-m | `toolbox/ml_ops_isapprox/isapprox.m` |  |
| `ismember` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/sorting_sets/ismember.rs::ismember` |  |
| `ismembertol` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/sorting_sets/ismembertol.rs::ismembertol` |  |
| `kron` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/shape/kron.rs::kron` |  |
| `ldivide` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/ldivide.rs::ldivide` |  |
| `le` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/logical/rel/le.rs::le` |  |
| `lt` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/logical/rel/lt.rs::lt` |  |
| `minus` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/minus.rs::minus` |  |
| `mldivide` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/ops/mldivide.rs::mldivide` |  |
| `mrdivide` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/ops/mrdivide.rs::mrdivide` |  |
| `mtimes` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/ops/mtimes.rs::mtimes` |  |
| `ne` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/logical/rel/ne.rs::ne` |  |
| `not` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/logical/bit/not.rs::not` |  |
| `numArgumentsFromSubscript` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/object_indexing.rs::numArgumentsFromSubscript` |  |
| `numunique` | ops | toolbox-m | `toolbox/ml_ops_numunique/numunique.m` |  |
| `or` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/logical/bit/or.rs::or` |  |
| `pagectranspose` | ops | toolbox-m | `toolbox/ml_ops_pagectranspose/pagectranspose.m` |  |
| `pagemldivide` | ops | toolbox-m | `toolbox/ml_ops_pagemldivide/pagemldivide.m` |  |
| `pagemrdivide` | ops | toolbox-m | `toolbox/ml_ops_pagemrdivide/pagemrdivide.m` |  |
| `pagemtimes` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/ops/pagemtimes.rs::pagemtimes` |  |
| `pagetranspose` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/ops/pagetranspose.rs::pagetranspose` |  |
| `paren` | ops | toolbox-m | `toolbox/ml_ops_paren/paren.m` |  |
| `plus` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/plus.rs::plus` |  |
| `power` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/power.rs::power` |  |
| `punct` | ops | toolbox-m | `toolbox/ml_ops_punct/punct.m` |  |
| `rdivide` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/rdivide.rs::rdivide` |  |
| `setdiff` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/sorting_sets/setdiff.rs::setdiff` |  |
| `setxor` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/sorting_sets/setxor.rs::setxor` |  |
| `subsasgn` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/object_indexing.rs::subsasgn` |  |
| `subsindex` | ops | toolbox-m | `toolbox/ml_ops_subsindex/subsindex.m` |  |
| `subsref` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/object_indexing.rs::subsref` |  |
| `tensorprod` | ops | toolbox-m | `toolbox/ml_ops_tensorprod/tensorprod.m` |  |
| `times` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/times.rs::times` |  |
| `transpose` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/ops/transpose.rs::transpose` |  |
| `uminus` | ops | toolbox-m | `toolbox/ml_ops_uminus/uminus.m` |  |
| `union` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/sorting_sets/union.rs::union` |  |
| `unique` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/sorting_sets/unique.rs::unique` |  |
| `uniquetol` | ops | toolbox-m | `toolbox/ml_ops_uniquetol/uniquetol.m` |  |
| `uplus` | ops | toolbox-m | `toolbox/ml_ops_uplus/uplus.m` |  |
| `vertcat` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/shape/vertcat.rs::vertcat` |  |
| `xor` | ops | 内核命令 | `runmat-runtime-0.6.2:src/builtins/logical/bit/xor.rs::xor` |  |
| `fminbnd` | optimfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/optim/fminbnd.rs::fminbnd` |  |
| `fminsearch` | optimfun | toolbox-m | `toolbox/optimization/fminsearch.m` | 运行时命中来自安装目录 `toolbox/` 副本（`which` 解析到 `F:\软件开发\TensorLab\toolbox\…`），内核注册宏未定位 → 按仓库事实记 `toolbox-m` |
| `fzero` | optimfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/optim/fzero.rs::fzero` |  |
| `lsqnonneg` | optimfun | toolbox-m | `toolbox/optimization/lsqnonneg.m` | 运行时命中来自安装目录 `toolbox/` 副本（`which` 解析到 `F:\软件开发\TensorLab\toolbox\…`），内核注册宏未定位 → 按仓库事实记 `toolbox-m` |
| `optimget` | optimfun | toolbox-m | `toolbox/optim_extra/optimget.m` | 运行时命中来自安装目录 `toolbox/` 副本（`which` 解析到 `F:\软件开发\TensorLab\toolbox\…`），内核注册宏未定位 → 按仓库事实记 `toolbox-m` |
| `optimplotfunccount` | optimfun | 未实现 | — |  |
| `optimplotfval` | optimfun | 未实现 | — |  |
| `optimplotx` | optimfun | 未实现 | — |  |
| `optimset` | optimfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/optim/optimset.rs::optimset` |  |
| `beep` | oss | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/host.rs::beep` | 返回 char `'on'/'off'` 并可设置状态；非法选项 `MATLAB:badopt`；发声 no-op |
| `cmdsep` | oss | toolbox-m | `toolbox/ml_oss_cmdsep/cmdsep.m` | 返回 string 标量 "&&" |
| `computer` | oss | toolbox-m | `toolbox/ml_oss_computer/computer.m` | Windows 'PCWIN64' |
| `dos` | oss | toolbox-m | `toolbox/ml_oss_dos/dos.m` | m 层包装内核 `system` |
| `isenv` | oss | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/compat.rs::isenv` |  |
| `ismac` | oss | toolbox-m | `toolbox/ml_oss_ismac/ismac.m` |  |
| `ispc` | oss | toolbox-m | `toolbox/ml_oss_ispc/ispc.m` |  |
| `isunix` | oss | toolbox-m | `toolbox/ml_oss_isunix/isunix.m` |  |
| `loadenv` | oss | 未实现 | — |  |
| `matlabProcessID` | oss | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/host.rs::matlabProcessID` | 返回当前进程 id 的 **uint64** 标量；带参报 maxrhs |
| `memory` | oss | 未实现 | — |  |
| `setenv` | oss | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/setenv.rs::setenv` |  |
| `system` | oss | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/compat.rs::system` |  |
| `unix` | oss | toolbox-m | `toolbox/ml_oss_unix/unix.m` | m 层包装内核 `system` |
| `unsetenv` | oss | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/compat.rs::unsetenv` |  |
| `canUseGPU` | parallel | 未实现 | — |  |
| `canUseParallelPool` | parallel | 未实现 | — |  |
| `parfeval` | parallel | 未实现 | — |  |
| `parfevalOnAll` | parallel | 未实现 | — |  |
| `parforOptions` | parallel | 未实现 | — |  |
| `ticBytes` | parallel | 未实现 | — |  |
| `tocBytes` | parallel | 未实现 | — |  |
| `pathtool` | pathtool | 未实现 | — |  |
| `automesh` | polyfun | 未实现 | — | 返回 mesh 对象（需要 classdef/mesh 类），C 类：对象不可数值对比 |
| `boundary` | polyfun | 未实现 | — | Alpha shape：需 Delaunay + alpha 半径参数与三角化对象语义，C 类/后续批次 |
| `boundaryshape` | polyfun | 未实现 | — | 返回 polyshape 边界对象，C 类：对象不可数值对比 |
| `convhull` | polyfun | toolbox-m | `toolbox/ml_polyfun_convhull/convhull.m` |  |
| `convhulln` | polyfun | toolbox-m | `toolbox/ml_polyfun_convhulln/convhulln.m` | 仅 2-D |
| `delaunay` | polyfun | toolbox-m | `toolbox/ml_polyfun_delaunay/delaunay.m` |  |
| `delaunayn` | polyfun | toolbox-m | `toolbox/ml_polyfun_delaunayn/delaunayn.m` | 仅 2-D |
| `dsearchn` | polyfun | toolbox-m | `toolbox/ml_polyfun_dsearchn/dsearchn.m` | 仅两参形式 |
| `griddata` | polyfun | toolbox-m | `toolbox/ml_polyfun_griddata/griddata.m` |  |
| `griddatan` | polyfun | toolbox-m | `toolbox/ml_polyfun_griddatan/griddatan.m` | 仅 2-D |
| `inpolygon` | polyfun | toolbox-m | `toolbox/ml_polyfun_inpolygon/inpolygon.m` |  |
| `interp1` | polyfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/interpolation/interp1.rs::interp1` |  |
| `interp1q` | polyfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/interpolation/interp1q.rs::interp1q` |  |
| `interp2` | polyfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/interpolation/interp2.rs::interp2` |  |
| `interp3` | polyfun | toolbox-m | `toolbox/ml_polyfun_interp3/interp3.m` |  |
| `interpft` | polyfun | toolbox-m | `toolbox/ml_polyfun_interpft/interpft.m` | 仅 1-D |
| `interpn` | polyfun | toolbox-m | `toolbox/ml_polyfun_interpn/interpn.m` | 仅 2-D 网格向量形式 |
| `makima` | polyfun | toolbox-m | `toolbox/ml_polyfun_makima/makima.m` |  |
| `mkpp` | polyfun | toolbox-m | `toolbox/ml_polyfun_mkpp/mkpp.m` |  |
| `nsidedpoly` | polyfun | 未实现 | — | 返回 polyshape 对象，C 类：对象不可数值对比 |
| `pchip` | polyfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/interpolation/pchip.rs::pchip` |  |
| `poly` | polyfun | toolbox-m | `toolbox/ml_polyfun_poly/poly.m` |  |
| `polyarea` | polyfun | toolbox-m | `toolbox/ml_polyfun_polyarea/polyarea.m` |  |
| `polybuffer` | polyfun | 未实现 | — | 返回 polyshape 缓冲区对象，C 类：对象不可数值对比 |
| `polyder` | polyfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/poly/polyder.rs::polyder` |  |
| `polydiv` | polyfun | toolbox-m | `toolbox/ml_polyfun_polydiv/polydiv.m` |  |
| `polyfit` | polyfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/poly/polyfit.rs::polyfit` |  |
| `polyint` | polyfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/poly/polyint.rs::polyint` |  |
| `polyshape` | polyfun | 未实现 | — | 返回 polyshape 对象（classdef），C 类：对象不可数值对比 |
| `polyval` | polyfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/poly/polyval.rs::polyval` |  |
| `polyvalm` | polyfun | toolbox-m | `toolbox/ml_polyfun_polyvalm/polyvalm.m` |  |
| `ppval` | polyfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/interpolation/ppval.rs::ppval` |  |
| `pwch` | polyfun | toolbox-m | `toolbox/ml_polyfun_pwch/pwch.m` |  |
| `qhull` | polyfun | 未实现 | — | **阻塞**：Qhull MEX 低层接口（`help qhull` 只有版权声明，实际由 convhulln/delaunayn/voronoin 调用）。N 维凸包 clean-room 重写不在本轮范围 |
| `rectint` | polyfun | toolbox-m | `toolbox/ml_polyfun_rectint/rectint.m` |  |
| `roots` | polyfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/poly/roots.rs::roots` |  |
| `spline` | polyfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/interpolation/spline.rs::spline` |  |
| `splncore` | polyfun | 未实现 | — | 样条内部核心（无公开语义），C 类：内部函数不实现 |
| `stlread` | polyfun | 未实现 | — | **阻塞**：返回 `triangulation` 对象（库类 classdef），无该类无法构造返回值，用例也无法数值对比 |
| `stlwrite` | polyfun | 未实现 | — | **阻塞**：入参为 `triangulation | delaunayTriangulation` 对象（库类），同 stlread |
| `tsearchn` | polyfun | toolbox-m | `toolbox/ml_polyfun_tsearchn/tsearchn.m` | 仅 2-D |
| `unmkpp` | polyfun | toolbox-m | `toolbox/ml_polyfun_unmkpp/unmkpp.m` |  |
| `voronoin` | polyfun | 未实现 | — | **阻塞**：依赖 Qhull（N 维 Voronoi）+“无穷远顶点索引 1”约定；2-D 可由现有 delaunay 推导，但 N-D/索引/顺序对齐需 Qhull |
| `xychk` | polyfun | 未实现 | — | 内部校验器（0 输出），C 类：不可数值对比 |
| `xyzchk` | polyfun | 未实现 | — | 内部校验器（0 输出），C 类：不可数值对比 |
| `xyzvchk` | polyfun | 未实现 | — | 内部校验器（0 输出），C 类：不可数值对比 |
| `currentProject` | project | 未实现 | — |  |
| `newCustomTask` | project | 未实现 | — |  |
| `openProject` | project | 未实现 | — |  |
| `rand` | randfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/creation/rand.rs::rand` |  |
| `randi` | randfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/creation/randi.rs::randi` |  |
| `randn` | randfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/creation/randn.rs::randn` |  |
| `randperm` | randfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/creation/randperm.rs::randperm` |  |
| `RandStream` | randfun | 未实现 | — | 随机流对象（需 classdef/对象语义），C 类/gap |
| `rng` | randfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/stats/random/rng.rs::rng` |  |
| `gather` | remotearray | 内核命令 | `runmat-runtime-0.6.2:src/builtins/acceleration/gpu/gather.rs::gather` |  |
| `instrcb` | serial | 未实现 | — |  |
| `instrfind` | serial | 未实现 | — |  |
| `instrfindall` | serial | 未实现 | — |  |
| `serial` | serial | 未实现 | — |  |
| `seriallist` | serial | 未实现 | — |  |
| `serialExplorer` | serialport | 未实现 | — |  |
| `serialport` | serialport | 未实现 | — |  |
| `serialportfind` | serialport | 未实现 | — |  |
| `serialportlist` | serialport | 未实现 | — |  |
| `amd` | sparfun | toolbox-m | `toolbox/ml_sparfun_amd/amd.m` |  |
| `bicg` | sparfun | toolbox-m | `toolbox/ml_sparfun_bicg/bicg.m` |  |
| `bicgstab` | sparfun | toolbox-m | `toolbox/ml_sparfun_bicgstab/bicgstab.m` |  |
| `bicgstabl` | sparfun | toolbox-m | `toolbox/ml_sparfun_bicgstabl/bicgstabl.m` |  |
| `cgs` | sparfun | toolbox-m | `toolbox/ml_sparfun_cgs/cgs.m` |  |
| `colamd` | sparfun | toolbox-m | `toolbox/ml_sparfun_colamd/colamd.m` |  |
| `colperm` | sparfun | toolbox-m | `toolbox/ml_sparfun_colperm/colperm.m` |  |
| `delsq` | sparfun | toolbox-m | `toolbox/ml_sparfun_delsq/delsq.m` |  |
| `dissect` | sparfun | toolbox-m | `toolbox/ml_sparfun_dissect/dissect.m` |  |
| `dmperm` | sparfun | toolbox-m | `toolbox/ml_sparfun_dmperm/dmperm.m` |  |
| `eigs` | sparfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/factor/eigs.rs::eigs` |  |
| `equilibrate` | sparfun | toolbox-m | `toolbox/ml_sparfun_equilibrate/equilibrate.m` |  |
| `etree` | sparfun | toolbox-m | `toolbox/ml_sparfun_etree/etree.m` |  |
| `full` | sparfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/creation/full.rs::full` |  |
| `gmres` | sparfun | toolbox-m | `toolbox/numerics_gmres/gmres.m` | 运行时命中来自安装目录 `toolbox/` 副本（`which` 解析到 `F:\软件开发\TensorLab\toolbox\…`），内核注册宏未定位 → 按仓库事实记 `toolbox-m` |
| `ichol` | sparfun | toolbox-m | `toolbox/ml_sparfun_ichol/ichol.m` |  |
| `ilu` | sparfun | toolbox-m | `toolbox/ml_sparfun_ilu/ilu.m` |  |
| `issparse` | sparfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/logical/tests/issparse.rs::issparse` |  |
| `lsqr` | sparfun | toolbox-m | `toolbox/ml_sparfun_lsqr/lsqr.m` |  |
| `minres` | sparfun | toolbox-m | `toolbox/ml_sparfun_minres/minres.m` |  |
| `nested` | sparfun | toolbox-m | `toolbox/ml_sparfun_nested/nested.m` |  |
| `nnz` | sparfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/reduction/nnz.rs::nnz` |  |
| `nonzeros` | sparfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/creation/sparse/mod.rs::nonzeros` |  |
| `numgrid` | sparfun | toolbox-m | `toolbox/ml_sparfun_numgrid/numgrid.m` |  |
| `nzmax` | sparfun | toolbox-m | `toolbox/ml_sparfun_nzmax/nzmax.m` |  |
| `pcg` | sparfun | toolbox-m | `toolbox/numerics_pcg/pcg.m` | 运行时命中来自安装目录 `toolbox/` 副本（`which` 解析到 `F:\软件开发\TensorLab\toolbox\…`），内核注册宏未定位 → 按仓库事实记 `toolbox-m` |
| `qmr` | sparfun | toolbox-m | `toolbox/ml_sparfun_qmr/qmr.m` |  |
| `rjr` | sparfun | toolbox-m | `toolbox/ml_sparfun_rjr/rjr.m` |  |
| `spalloc` | sparfun | toolbox-m | `toolbox/ml_sparfun_spalloc/spalloc.m` |  |
| `sparse` | sparfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/creation/sparse/mod.rs::sparse` |  |
| `spaugment` | sparfun | toolbox-m | `toolbox/ml_sparfun_spaugment/spaugment.m` |  |
| `spconvert` | sparfun | toolbox-m | `toolbox/ml_sparfun_spconvert/spconvert.m` |  |
| `spdiags` | sparfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/creation/sparse/mod.rs::spdiags` |  |
| `speye` | sparfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/creation/sparse/mod.rs::speye` |  |
| `spfun` | sparfun | toolbox-m | `toolbox/ml_sparfun_spfun/spfun.m` |  |
| `spones` | sparfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/creation/sparse/mod.rs::spones` |  |
| `spparms` | sparfun | toolbox-m | `toolbox/ml_sparfun_spparms/spparms.m` |  |
| `sprand` | sparfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/creation/sparse/mod.rs::sprand` |  |
| `sprandn` | sparfun | toolbox-m | `toolbox/ml_sparfun_sprandn/sprandn.m` |  |
| `sprandsym` | sparfun | toolbox-m | `toolbox/ml_sparfun_sprandsym/sprandsym.m` |  |
| `sprank` | sparfun | toolbox-m | `toolbox/ml_sparfun_sprank/sprank.m` |  |
| `svds` | sparfun | toolbox-m | `toolbox/ml_sparfun_svds/svds.m` |  |
| `svdsketch` | sparfun | toolbox-m | `toolbox/ml_sparfun_svdsketch/svdsketch.m` |  |
| `symamd` | sparfun | toolbox-m | `toolbox/ml_sparfun_symamd/symamd.m` |  |
| `symbfact` | sparfun | toolbox-m | `toolbox/ml_sparfun_symbfact/symbfact.m` |  |
| `symmlq` | sparfun | toolbox-m | `toolbox/ml_sparfun_symmlq/symmlq.m` |  |
| `symrcm` | sparfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/structure/symrcm.rs::symrcm` |  |
| `tfqmr` | sparfun | toolbox-m | `toolbox/ml_sparfun_tfqmr/tfqmr.m` |  |
| `treelayout` | sparfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/graph/mod.rs::treelayout` |  |
| `unmesh` | sparfun | toolbox-m | `toolbox/ml_sparfun_unmesh/unmesh.m` |  |
| `airy` | specfun | toolbox-m | `toolbox/ml-specfun/airy.m` |  |
| `besselh` | specfun | toolbox-m | `toolbox/ml-specfun/besselh.m` |  |
| `besseli` | specfun | toolbox-m | `toolbox/ml-specfun/besseli.m` |  |
| `besselj` | specfun | toolbox-m | `toolbox/ml-specfun/besselj.m` |  |
| `besselk` | specfun | toolbox-m | `toolbox/ml-specfun/besselk.m` |  |
| `bessely` | specfun | toolbox-m | `toolbox/ml-specfun/bessely.m` |  |
| `beta` | specfun | toolbox-m | `toolbox/ml-specfun/beta.m` |  |
| `betainc` | specfun | toolbox-m | `toolbox/ml-specfun/betainc.m` |  |
| `betaincinv` | specfun | toolbox-m | `toolbox/ml-specfun/betaincinv.m` |  |
| `betaln` | specfun | toolbox-m | `toolbox/ml-specfun/betaln.m` |  |
| `cart2pol` | specfun | toolbox-m | `toolbox/ml-specfun/cart2pol.m` |  |
| `cart2sph` | specfun | toolbox-m | `toolbox/ml-specfun/cart2sph.m` |  |
| `cross` | specfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/ops/cross.rs::cross` |  |
| `dot` | specfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/linalg/ops/dot.rs::dot` |  |
| `ellipj` | specfun | toolbox-m | `toolbox/ml-specfun/ellipj.m` |  |
| `ellipke` | specfun | toolbox-m | `toolbox/ml-specfun/ellipke.m` |  |
| `erf` | specfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/erf.rs::erf` |  |
| `erfc` | specfun | toolbox-m | `toolbox/ml-specfun/erfc.m` |  |
| `erfcinv` | specfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/erfcinv.rs::erfcinv` |  |
| `erfcx` | specfun | toolbox-m | `toolbox/ml-specfun/erfcx.m` |  |
| `erfinv` | specfun | toolbox-m | `toolbox/ml-specfun/erfinv.m` |  |
| `expint` | specfun | toolbox-m | `toolbox/ml-specfun/expint.m` |  |
| `factor` | specfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/discrete/factor.rs::factor` |  |
| `factorial` | specfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/factorial.rs::factorial` |  |
| `gamma` | specfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/gamma.rs::gamma` |  |
| `gammainc` | specfun | toolbox-m | `toolbox/ml-specfun/gammainc.m` |  |
| `gammaincinv` | specfun | toolbox-m | `toolbox/ml-specfun/gammaincinv.m` |  |
| `gammaln` | specfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/elementwise/gammaln.rs::gammaln` |  |
| `gcd` | specfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/discrete/lcm.rs::gcd` |  |
| `isprime` | specfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/discrete/isprime.rs::isprime` |  |
| `lcm` | specfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/discrete/lcm.rs::lcm` |  |
| `legendre` | specfun | toolbox-m | `toolbox/ml-specfun/legendre.m` |  |
| `matchpairs` | specfun | toolbox-m | `toolbox/ml-specfun/matchpairs.m` |  |
| `nchoosek` | specfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/creation/nchoosek.rs::nchoosek` |  |
| `perms` | specfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/array/creation/perms.rs::perms` |  |
| `pol2cart` | specfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/trigonometry/pol2cart.rs::pol2cart` |  |
| `primes` | specfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/math/discrete/primes.rs::primes` |  |
| `psi` | specfun | toolbox-m | `toolbox/ml-specfun/psi.m` |  |
| `rat` | specfun | toolbox-m | `toolbox/ml-specfun/rat.m` |  |
| `rats` | specfun | toolbox-m | `toolbox/ml-specfun/rats.m` |  |
| `sph2cart` | specfun | toolbox-m | `toolbox/ml-specfun/sph2cart.m` |  |
| `matlabdrive` | storage | 未实现 | — |  |
| `alphanumericBoundary` | strfun | 未实现 | — | 返回 pattern 对象（classdef），C 类：对象不可数值对比 |
| `alphanumericsPattern` | strfun | 未实现 | — | 返回 pattern 对象（classdef），C 类：对象不可数值对比 |
| `append` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/transform/compat.rs::append` |  |
| `asFewOfPattern` | strfun | 未实现 | — | 返回 pattern 对象（classdef），C 类：对象不可数值对比 |
| `asManyOfPattern` | strfun | 未实现 | — | 返回 pattern 对象（classdef），C 类：对象不可数值对比 |
| `base2dec` | strfun | toolbox-m | `toolbox/ml_strfun_base2dec/base2dec.m` |  |
| `bin2dec` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/comms/binary_conversion.rs::bin2dec` |  |
| `blanks` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/core/compat.rs::blanks` |  |
| `caseInsensitivePattern` | strfun | 未实现 | — | 返回 pattern 对象（classdef），C 类：对象不可数值对比 |
| `caseSensitivePattern` | strfun | 未实现 | — | 返回 pattern 对象（classdef），C 类：对象不可数值对比 |
| `cellstr` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/cells/core/cellstr.rs::cellstr` |  |
| `char` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/core/char.rs::char` |  |
| `characterListPattern` | strfun | 未实现 | — | 返回 pattern 对象（classdef），C 类：对象不可数值对比 |
| `compose` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/core/compose.rs::compose` |  |
| `contains` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/search/contains.rs::contains` |  |
| `convertCharsToStrings` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/core/compat.rs::convertCharsToStrings` |  |
| `convertContainedStringsToChars` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/core/compat.rs::convertContainedStringsToChars` |  |
| `convertStringsToChars` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/core/compat.rs::convertStringsToChars` |  |
| `count` | strfun | toolbox-m | `toolbox/ml_strfun_count/count.m` |  |
| `deblank` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/transform/compat.rs::deblank` |  |
| `dec2base` | strfun | toolbox-m | `toolbox/ml_strfun_dec2base/dec2base.m` |  |
| `dec2bin` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/comms/binary_conversion.rs::dec2bin` |  |
| `dec2hex` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/comms/binary_conversion.rs::dec2hex` |  |
| `digitBoundary` | strfun | 未实现 | — | 返回 pattern 对象（classdef），C 类：对象不可数值对比 |
| `digitsPattern` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/core/compat.rs::digitsPattern` |  |
| `endsWith` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/search/endswith.rs::endsWith` |  |
| `erase` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/transform/erase.rs::erase` |  |
| `eraseBetween` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/transform/erasebetween.rs::eraseBetween` |  |
| `extract` | strfun | toolbox-m | `toolbox/strfun_extract/extract.m` | PAT 按字面文本取非重叠匹配；char→N×1 cell（无匹配 0×1）、cell→同尺寸 cell；gap：pattern 对象、cell 多匹配 |
| `extractAfter` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/transform/compat.rs::extractAfter` |  |
| `extractBefore` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/transform/compat.rs::extractBefore` |  |
| `extractBetween` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/transform/extractbetween.rs::extractBetween` |  |
| `findstr` | strfun | toolbox-m | `toolbox/ml_strfun_findstr/findstr.m` |  |
| `hex2dec` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/comms/binary_conversion.rs::hex2dec` |  |
| `hex2num` | strfun | toolbox-m | `toolbox/ml_strfun_hex2num/hex2num.m` |  |
| `insertAfter` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/transform/compat.rs::insertAfter` |  |
| `insertBefore` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/transform/compat.rs::insertBefore` |  |
| `int2str` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/core/int2str.rs::int2str` |  |
| `iscellstr` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/cells/core/iscellstr.rs::iscellstr` |  |
| `ischar` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/ischar.rs::ischar` |  |
| `isletter` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/core/compat.rs::isletter` |  |
| `isspace` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/core/compat.rs::isspace` |  |
| `isstr` | strfun | toolbox-m | `toolbox/ml_strfun_isstr/isstr.m` |  |
| `isstring` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/isstring.rs::isstring` |  |
| `isStringScalar` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/core/compat.rs::isStringScalar` |  |
| `isstrprop` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/core/compat.rs::isstrprop` |  |
| `join` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/transform/join.rs::join` |  |
| `letterBoundary` | strfun | 未实现 | — | 返回 pattern 对象（classdef），C 类：对象不可数值对比 |
| `lettersPattern` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/core/compat.rs::lettersPattern` |  |
| `lineBoundary` | strfun | 未实现 | — | 返回 pattern 对象（classdef），C 类：对象不可数值对比 |
| `lookAheadBoundary` | strfun | 未实现 | — | 返回 pattern 对象（classdef），C 类：对象不可数值对比 |
| `lookBehindBoundary` | strfun | 未实现 | — | 返回 pattern 对象（classdef），C 类：对象不可数值对比 |
| `lower` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/transform/lower.rs::lower` |  |
| `maskedPattern` | strfun | 未实现 | — | 返回 pattern 对象（classdef），C 类：对象不可数值对比 |
| `mat2str` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/core/compat.rs::mat2str` |  |
| `matches` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/transform/compat.rs::matches` |  |
| `mustBeNonzeroLengthText` | strfun | 内核命令 | `kernel::mustBeNonzeroLengthText` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `mustBeText` | strfun | 内核命令 | `kernel::mustBeText` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `mustBeTextScalar` | strfun | 内核命令 | `kernel::mustBeTextScalar` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `namedPattern` | strfun | 未实现 | — | 返回 pattern 对象（classdef），C 类：对象不可数值对比 |
| `native2unicode` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/core/compat.rs::native2unicode` |  |
| `newline` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/core/compat.rs::newline` |  |
| `num2hex` | strfun | toolbox-m | `toolbox/ml_strfun_num2hex/num2hex.m` |  |
| `num2str` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/core/num2str.rs::num2str` |  |
| `optionalPattern` | strfun | 未实现 | — | 返回 pattern 对象（classdef），C 类：对象不可数值对比 |
| `pad` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/transform/pad.rs::pad` |  |
| `possessivePattern` | strfun | 未实现 | — | 返回 pattern 对象（classdef），C 类：对象不可数值对比 |
| `regexp` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/regex/regexp.rs::regexp` |  |
| `regexpi` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/regex/regexpi.rs::regexpi` |  |
| `regexpPattern` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/core/compat.rs::regexpPattern` |  |
| `regexprep` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/regex/regexprep.rs::regexprep` |  |
| `regexptranslate` | strfun | toolbox-m | `toolbox/ml_strfun_regexptranslate/regexptranslate.m` |  |
| `replace` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/transform/replace.rs::replace` |  |
| `replaceBetween` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/transform/compat.rs::replaceBetween` |  |
| `reverse` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/transform/compat.rs::reverse` |  |
| `setstr` | strfun | toolbox-m | `toolbox/ml_strfun_setstr/setstr.m` |  |
| `split` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/transform/split.rs::split` |  |
| `splitlines` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/transform/compat.rs::splitlines` |  |
| `sprintf` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/core/sprintf.rs::sprintf` |  |
| `sscanf` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/core/compat.rs::sscanf` |  |
| `startsWith` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/search/startswith.rs::startsWith` |  |
| `str2double` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/core/str2double.rs::str2double` |  |
| `str2mat` | strfun | toolbox-m | `toolbox/ml_strfun_str2mat/str2mat.m` |  |
| `str2num` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/core/compat.rs::str2num` |  |
| `strcat` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/transform/strcat.rs::strcat` |  |
| `strcmp` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/core/strcmp.rs::strcmp` |  |
| `strcmpi` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/core/strcmpi.rs::strcmpi` |  |
| `strfind` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/search/strfind.rs::strfind` |  |
| `strings` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/core/strings.rs::strings` |  |
| `strip` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/transform/strip.rs::strip` |  |
| `strjoin` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/transform/strjoin.rs::strjoin` |  |
| `strjust` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/transform/compat.rs::strjust` |  |
| `strlength` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/core/strlength.rs::strlength` |  |
| `strmatch` | strfun | toolbox-m | `toolbox/ml_strfun_strmatch/strmatch.m` |  |
| `strncmp` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/core/strncmp.rs::strncmp` |  |
| `strncmpi` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/core/compat.rs::strncmpi` |  |
| `strread` | strfun | toolbox-m | `toolbox/strfun_strread/strread.m` | legacy 内存文本解析：token 流按格式项分行、'delimiter'；输出数须等于格式项数 |
| `strrep` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/transform/strrep.rs::strrep` |  |
| `strsplit` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/transform/split.rs::strsplit` |  |
| `strtok` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/core/compat.rs::strtok` |  |
| `strtrim` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/transform/strtrim.rs::strtrim` |  |
| `strvcat` | strfun | toolbox-m | `toolbox/ml_strfun_strvcat/strvcat.m` |  |
| `textBoundary` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/core/compat.rs::textBoundary` |  |
| `unicode2native` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/core/unicode2native.rs::unicode2native` |  |
| `upper` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/transform/upper.rs::upper` |  |
| `whitespaceBoundary` | strfun | 未实现 | — | 返回 pattern 对象（classdef），C 类：对象不可数值对比 |
| `whitespacePattern` | strfun | 未实现 | — | 返回 pattern 对象（classdef），C 类：对象不可数值对比 |
| `wildcardPattern` | strfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/strings/core/compat.rs::wildcardPattern` |  |
| `sysobjupdate` | system | 未实现 | — |  |
| `backgroundPool` | taskpool | 未实现 | — |  |
| `functiontests` | testframework | 内核命令 | `runmat-runtime-0.6.2:src/builtins/testing/functiontests.rs::functiontests` |  |
| `runperf` | testframework | 未实现 | — |  |
| `runtests` | testframework | 内核命令 | `runmat-runtime-0.6.2:src/builtins/diagnostics/runtests.rs::runtests` |  |
| `testrunner` | testframework | 未实现 | — |  |
| `testsuite` | testframework | 内核命令 | `runmat-runtime-0.6.2:src/builtins/testing/testsuite.rs::testsuite` |  |
| `addtodate` | timefun | toolbox-m | `toolbox/ml_timefun_addtodate/addtodate.m` |  |
| `calendar` | timefun | toolbox-m | `toolbox/ml_timefun_calendar/calendar.m` |  |
| `clock` | timefun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/datetime/mod.rs::clock` |  |
| `cputime` | timefun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/timing/cputime.rs::cputime` |  |
| `date` | timefun | toolbox-m | `toolbox/ml_timefun_date/date.m` |  |
| `datenum` | timefun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/datetime/mod.rs::datenum` |  |
| `datestr` | timefun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/datetime/mod.rs::datestr` |  |
| `datetick` | timefun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/datetime/mod.rs::datetick` |  |
| `datevec` | timefun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/datetime/mod.rs::datevec` |  |
| `day` | timefun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/datetime/mod.rs::day` |  |
| `eomdate` | timefun | toolbox-m | `toolbox/ml_timefun_eomdate/eomdate.m` |  |
| `eomday` | timefun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/datetime/mod.rs::eomday` |  |
| `etime` | timefun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/datetime/mod.rs::etime` |  |
| `hour` | timefun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/datetime/mod.rs::hour` |  |
| `lweekdate` | timefun | toolbox-m | `toolbox/ml_timefun_lweekdate/lweekdate.m` |  |
| `m2xdate` | timefun | toolbox-m | `toolbox/ml_timefun_m2xdate/m2xdate.m` |  |
| `minute` | timefun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/datetime/mod.rs::minute` |  |
| `month` | timefun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/datetime/mod.rs::month` |  |
| `months` | timefun | toolbox-m | `toolbox/ml_timefun_months/months.m` |  |
| `now` | timefun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/datetime/mod.rs::now` |  |
| `nweekdate` | timefun | toolbox-m | `toolbox/ml_timefun_nweekdate/nweekdate.m` |  |
| `pause` | timefun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/timing/pause.rs::pause` |  |
| `quarter` | timefun | toolbox-m | `toolbox/ml_timefun_quarter/quarter.m` |  |
| `second` | timefun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/datetime/mod.rs::second` |  |
| `tic` | timefun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/timing/tic.rs::tic` |  |
| `timeit` | timefun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/timing/timeit.rs::timeit` |  |
| `toc` | timefun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/timing/toc.rs::toc` |  |
| `today` | timefun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/datetime/mod.rs::today` |  |
| `weekday` | timefun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/datetime/mod.rs::weekday` |  |
| `weeknum` | timefun | toolbox-m | `toolbox/ml_timefun_weeknum/weeknum.m` |  |
| `x2mdate` | timefun | toolbox-m | `toolbox/ml_timefun_x2mdate/x2mdate.m` |  |
| `year` | timefun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/datetime/mod.rs::year` |  |
| `timer` | timerfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/timing/timer.rs::timer` |  |
| `timerfind` | timerfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/timing/timer.rs::timerfind` |  |
| `timerfindall` | timerfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/timing/timer.rs::timerfindall` |  |
| `simulinkts2ts` | timeseries | 未实现 | — |  |
| `timeseries` | timeseries | 未实现 | — |  |
| `tsAlignSizes` | timeseries | 未实现 | — |  |
| `tsAnalyzeAbsTime` | timeseries | 未实现 | — |  |
| `tsarrayFcn` | timeseries | 未实现 | — |  |
| `tsChkTime` | timeseries | 未实现 | — |  |
| `tscollection` | timeseries | 未实现 | — |  |
| `tsdateinterval` | timeseries | 未实现 | — |  |
| `tsgetDateFormat` | timeseries | 未实现 | — |  |
| `tsgetrelativetime` | timeseries | 未实现 | — |  |
| `tsinterp` | timeseries | 未实现 | — |  |
| `tsIsDateFormat` | timeseries | 未实现 | — |  |
| `tsIsSameTime` | timeseries | 未实现 | — |  |
| `tsnaniqr` | timeseries | 未实现 | — |  |
| `tsnanmax` | timeseries | 未实现 | — |  |
| `tsnanmean` | timeseries | 未实现 | — |  |
| `tsnanmedian` | timeseries | 未实现 | — |  |
| `tsnanmin` | timeseries | 未实现 | — |  |
| `tsnanmode` | timeseries | 未实现 | — |  |
| `tsnanstd` | timeseries | 未实现 | — |  |
| `tsnansum` | timeseries | 未实现 | — |  |
| `tsnanvar` | timeseries | 未实现 | — |  |
| `tsnewevent` | timeseries | 未实现 | — |  |
| `tspnmatch` | timeseries | 未实现 | — |  |
| `tsprctile` | timeseries | 未实现 | — |  |
| `tspvformat` | timeseries | 未实现 | — |  |
| `tssorttime` | timeseries | 未实现 | — |  |
| `tsunitconv` | timeseries | 未实现 | — |  |
| `utTrimNans` | timeseries | 未实现 | — |  |
| `uttsget` | timeseries | 未实现 | — |  |
| `mltbxfinfo` | toolbox_packaging | 未实现 | — |  |
| `uibutton` | uicomponents | 未实现 | — |  |
| `uicheckbox` | uicomponents | 未实现 | — |  |
| `uicolorpicker` | uicomponents | 未实现 | — |  |
| `uidatepicker` | uicomponents | 未实现 | — |  |
| `uidropdown` | uicomponents | 未实现 | — |  |
| `uieditfield` | uicomponents | 未实现 | — |  |
| `uigauge` | uicomponents | 未实现 | — |  |
| `uigridlayout` | uicomponents | 未实现 | — |  |
| `uiheading` | uicomponents | 未实现 | — |  |
| `uihtml` | uicomponents | 未实现 | — |  |
| `uihyperlink` | uicomponents | 未实现 | — |  |
| `uiimage` | uicomponents | 未实现 | — |  |
| `uiknob` | uicomponents | 未实现 | — |  |
| `uilabel` | uicomponents | 未实现 | — |  |
| `uilamp` | uicomponents | 未实现 | — |  |
| `uilistbox` | uicomponents | 未实现 | — |  |
| `uiradiobutton` | uicomponents | 未实现 | — |  |
| `uislider` | uicomponents | 未实现 | — |  |
| `uispinner` | uicomponents | 未实现 | — |  |
| `uistyle` | uicomponents | 未实现 | — |  |
| `uiswitch` | uicomponents | 未实现 | — |  |
| `uitextarea` | uicomponents | 未实现 | — |  |
| `uitogglebutton` | uicomponents | 未实现 | — |  |
| `uitree` | uicomponents | 未实现 | — |  |
| `uitreenode` | uicomponents | 未实现 | — |  |
| `uitimescope` | uiscopes | 未实现 | — |  |
| `activateuimode` | uitools | 未实现 | — |  |
| `addlistener` | uitools | 内核命令 | `runmat-runtime-0.6.2:src/builtins/introspection/addlistener.rs::addlistener` |  |
| `align` | uitools | 未实现 | — |  |
| `allchild` | uitools | 未实现 | — |  |
| `awtcreate` | uitools | 未实现 | — |  |
| `awtinvoke` | uitools | 未实现 | — |  |
| `btndown` | uitools | 未实现 | — |  |
| `btngroup` | uitools | 未实现 | — |  |
| `btnicon` | uitools | 未实现 | — |  |
| `btnpress` | uitools | 未实现 | — |  |
| `btnresize` | uitools | 未实现 | — |  |
| `btnstate` | uitools | 未实现 | — |  |
| `btnup` | uitools | 未实现 | — |  |
| `clipboard` | uitools | 未实现 | — |  |
| `cshelp` | uitools | 未实现 | — |  |
| `dialog` | uitools | 未实现 | — |  |
| `disableLegacyPadding` | uitools | 未实现 | — |  |
| `dragrect` | uitools | 未实现 | — |  |
| `editmenufcn` | uitools | 未实现 | — |  |
| `enableLegacyPadding` | uitools | 未实现 | — |  |
| `errordlg` | uitools | 未实现 | — |  |
| `export2wsdlg` | uitools | 未实现 | — |  |
| `figflag` | uitools | 未实现 | — |  |
| `fignamer` | uitools | 未实现 | — |  |
| `filemenufcn` | uitools | 未实现 | — |  |
| `findfigs` | uitools | 未实现 | — |  |
| `getDefaultFigurePosition` | uitools | 未实现 | — |  |
| `getDefaultFigureUnits` | uitools | 未实现 | — |  |
| `getpixelposition` | uitools | 未实现 | — |  |
| `getptr` | uitools | 未实现 | — |  |
| `getstatus` | uitools | 未实现 | — |  |
| `getuimode` | uitools | 未实现 | — |  |
| `ginput` | uitools | 未实现 | — |  |
| `guidata` | uitools | 未实现 | — |  |
| `guihandles` | uitools | 未实现 | — |  |
| `hasuimode` | uitools | 未实现 | — |  |
| `helpdlg` | uitools | 未实现 | — |  |
| `helpmenufcn` | uitools | 未实现 | — |  |
| `icondisp` | uitools | 未实现 | — |  |
| `inputdlg` | uitools | 未实现 | — |  |
| `insertmenufcn` | uitools | 未实现 | — |  |
| `inspect` | uitools | 未实现 | — |  |
| `isactiveuimode` | uitools | 未实现 | — |  |
| `javacomponent` | uitools | 未实现 | — |  |
| `listdlg` | uitools | 未实现 | — |  |
| `listfonts` | uitools | 未实现 | — |  |
| `makemenu` | uitools | 未实现 | — |  |
| `menu` | uitools | 未实现 | — |  |
| `menulabel` | uitools | 未实现 | — |  |
| `movegui` | uitools | 未实现 | — |  |
| `msgbox` | uitools | 未实现 | — |  |
| `overobj` | uitools | 未实现 | — |  |
| `popupstr` | uitools | 未实现 | — |  |
| `propedit` | uitools | 未实现 | — |  |
| `questdlg` | uitools | 未实现 | — |  |
| `remapfig` | uitools | 未实现 | — |  |
| `selectmoveresize` | uitools | 未实现 | — |  |
| `setpixelposition` | uitools | 未实现 | — |  |
| `setptr` | uitools | 未实现 | — |  |
| `setstatus` | uitools | 未实现 | — |  |
| `tabdlg` | uitools | 未实现 | — |  |
| `textwrap` | uitools | 未实现 | — |  |
| `tipoftheday` | uitools | 未实现 | — |  |
| `toolsmenufcn` | uitools | 未实现 | — |  |
| `uialert` | uitools | 未实现 | — |  |
| `uibuttongroup` | uitools | 未实现 | — |  |
| `uiclearmode` | uitools | 未实现 | — |  |
| `uiconfirm` | uitools | 未实现 | — |  |
| `uicontainer` | uitools | 未实现 | — |  |
| `uiexportdlg` | uitools | 未实现 | — |  |
| `uifigure` | uitools | 未实现 | — |  |
| `uiflowcontainer` | uitools | 未实现 | — |  |
| `uigetdir` | uitools | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/uigetdir.rs::uigetdir` |  |
| `uigetfile` | uitools | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/uigetfile.rs::uigetfile` |  |
| `uigetmodemanager` | uitools | 未实现 | — |  |
| `uigetpref` | uitools | 未实现 | — |  |
| `uigettool` | uitools | 未实现 | — |  |
| `uigettoolbar` | uitools | 未实现 | — |  |
| `uigridcontainer` | uitools | 未实现 | — |  |
| `uiload` | uitools | 未实现 | — |  |
| `uimode` | uitools | 未实现 | — |  |
| `uiopen` | uitools | 未实现 | — |  |
| `uipanel` | uitools | 未实现 | — |  |
| `uiprintdlg` | uitools | 未实现 | — |  |
| `uiprogressdlg` | uitools | 未实现 | — |  |
| `uipushtool` | uitools | 未实现 | — |  |
| `uiputfile` | uitools | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/uiputfile.rs::uiputfile` |  |
| `uirestore` | uitools | 未实现 | — |  |
| `uiresume` | uitools | 未实现 | — |  |
| `uisave` | uitools | 未实现 | — |  |
| `uisetcolor` | uitools | 未实现 | — |  |
| `uisetfont` | uitools | 未实现 | — |  |
| `uisetpref` | uitools | 未实现 | — |  |
| `uistack` | uitools | 未实现 | — |  |
| `uisuspend` | uitools | 未实现 | — |  |
| `uitab` | uitools | 未实现 | — |  |
| `uitabgroup` | uitools | 未实现 | — |  |
| `uitable` | uitools | 内核命令 | `runmat-runtime-0.6.2:src/builtins/table/builtins/constructors.rs::uitable` |  |
| `uitoggletool` | uitools | 未实现 | — |  |
| `uitoolbar` | uitools | 未实现 | — |  |
| `uitoolfactory` | uitools | 未实现 | — |  |
| `uiundo` | uitools | 未实现 | — |  |
| `uiwait` | uitools | 未实现 | — |  |
| `usejavacomponent` | uitools | 未实现 | — |  |
| `viewmenufcn` | uitools | 未实现 | — |  |
| `waitbar` | uitools | 内核命令 | `runmat-runtime-0.6.2:src/builtins/plotting/ops/waitbar.rs::waitbar` |  |
| `waitfor` | uitools | 未实现 | — |  |
| `waitforbuttonpress` | uitools | 未实现 | — |  |
| `warndlg` | uitools | 未实现 | — |  |
| `winmenu` | uitools | 未实现 | — |  |
| `wizard` | uitools | 未实现 | — |  |
| `mustBeA` | validators | 内核命令 | `kernel::mustBeA` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `mustBeFile` | validators | 内核命令 | `kernel::mustBeFile` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `mustBeFolder` | validators | 内核命令 | `kernel::mustBeFolder` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `mustBeUnderlyingType` | validators | 内核命令 | `kernel::mustBeUnderlyingType` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `mustBeValidVariableName` | validators | 内核命令 | `kernel::mustBeValidVariableName` | 运行时命中，但内核注册宏未定位（可能来自 VM intrinsic / 安装目录同名 .m） |
| `actxcontrol` | winfun | 未实现 | — |  |
| `actxcontrolcreateproperty` | winfun | 未实现 | — |  |
| `actxcontrollist` | winfun | 未实现 | — |  |
| `actxcontrolselect` | winfun | 未实现 | — |  |
| `actxGetRunningServer` | winfun | 未实现 | — |  |
| `actxserver` | winfun | 未实现 | — |  |
| `comserver` | winfun | 未实现 | — |  |
| `ddeadv` | winfun | 未实现 | — |  |
| `ddeexec` | winfun | 未实现 | — |  |
| `ddeinit` | winfun | 未实现 | — |  |
| `ddepoke` | winfun | 未实现 | — |  |
| `ddereq` | winfun | 未实现 | — |  |
| `ddeterm` | winfun | 未实现 | — |  |
| `ddeunadv` | winfun | 未实现 | — |  |
| `enableservice` | winfun | 未实现 | — |  |
| `eventlisteners` | winfun | 未实现 | — |  |
| `isevent` | winfun | 未实现 | — |  |
| `registerevent` | winfun | 未实现 | — |  |
| `regmatlabserver` | winfun | 未实现 | — |  |
| `unregisterallevents` | winfun | 未实现 | — |  |
| `unregisterevent` | winfun | 未实现 | — |  |
| `winopen` | winfun | 未实现 | — |  |
| `winqueryreg` | winfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/compat.rs::winqueryreg` |  |
| `xmlread` | xmlfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/xml.rs::xmlread` |  |
| `xmlwrite` | xmlfun | 内核命令 | `runmat-runtime-0.6.2:src/builtins/io/repl_fs/xml.rs::xmlwrite` |  |
| `xslt` | xmlfun | 未实现 | — |  |

---

> **【K82 订正 2026-12-11 platform-eng】** §四 表内 `addPath` 行（`:1030`）备注里的「MATLAB 侧大小写不敏感」**作废**（R2026a 完全大小写敏感，实测 0/30）。订正行放在表后而**不插在表内**：本表是 2,214 行的记账表，表内插入会改变行数/计数口径。旧句原样保留，订正见 `docs/gaps.md` K82。
> **【K82 订正续 · `:1778` lastwarn，2026-12-11 platform-eng】** 本行路径栏原写 `toolbox/ml_lang_lastwarn/lastwarn.m`，**现状已变三层**：① **m 通道已停用** —— 该文件于 2026-12-11T03:18:36 改名为 `toolbox/ml_lang_lastwarn/lastwarn.m.disabled`（同目录、内容未动，592 B / `00A09A3E9EF282D53BAD7C22DB92970FB2C179E13809E3A23512B86078BEBF47`，`toolbox\` 下唯一 `.disabled`），`collect_toolbox_dirs`（`crates/tl-kernel/src/lib.rs:600-625`）只把目录 `addpath`，m 解析只认 `.m` ⇒ **不再被加载**；② **内核内建已写码、未编入锚 exe** —— `runmat-runtime-0.6.2:src/builtins/diagnostics/lastwarn.rs::lastwarn` 存在（7,663 B，mtime 2026-12-11T03:20:49），但锚 `docs/review/2026-12-09-l2-elfun-inv-inf/exe-frozen/tensorlab-E223E4F4.exe`（180,822,528 B / `E223E4F4154B69D2ABDE47D37308CA701D70166A78ACFAD5222F0C20B67E2396`）**不含它**：findstr 查 `lastwarn: too many input arguments`（`lastwarn.rs:29` 逐字 arity 文案）= **ABSENT**、裸名 `lastwarn` = **ABSENT**，同批阳性对照 `warning: invalid input arguments`（`warning.rs:292`）= **PRESENT**、阴性对照随机串 = ABSENT（2026-12-11 03:2x 实测）；③ ⇒ **锚 exe 上 `lastwarn` 现为 Undefined**（后一句为行为推演，**未实跑**）；④ 本行因此既不能读作 `toolbox-m`，也**尚不能**读作 `内核命令`（未编入）；待新 exe 落地并复跑 `gate_lastwarn_cells.m` 的 7 格（N1–N3 / B1 / B2 / A1 / A2）后，才可改为 `runmat-runtime-0.6.2:src/builtins/diagnostics/lastwarn.rs::lastwarn`。**改前不得据本行判定 lastwarn 已实现。**
> **【`:2570` 追订 · 紧贴（2026-12-11 03:30 platform-eng）】** 上行「m 已停用」为**历史状态**：`toolbox/ml_lang_lastwarn/lastwarn.m` 已于 **2026-12-11T03:28 回退**（`.disabled` 已不存在；回退后 592 B / LF 18 / CR 0 / `00A09A3E…BEBF47`，mtime 未变），**当前树状态正常**；`lastwarn` 的对齐验收见 `TL-L2-L7-LASTWARN-WIRE` 结单。上行保留作历史值，不再当现状读。
## 五、未实现清单（Top 优先级建议，只给建议不实现）

分层依据：**基础语言/数值核心 > IO > 图形**，并对齐 `docs/parity-checklist.md` 与 `docs/toolboxes/*.md` 的现状。

### P0 · 基础语言 / 数值核心

> 基础语言 / 数值核心（`lang` `elfun` `elmat` `ops` `matfun` `datafun` `datatypes` `strfun` `polyfun` `funfun` `sparfun` `specfun` `general` `indexing` `timefun` `randfun` `validators` `matlab_sci`）——缺一个就差一大片脚本跑不起来

合计 **451** 个未实现。（另有 18 个语法关键字文件 `break`/`case`/`else`/`end`/`for`/`if`/`while` 等：表里按「不可作为函数调用」记为未实现，但它们是**语言语法**，TensorLab 的 `if`/`for`/`while`/`try` 已支持，不算功能缺口。）

- **`funfun`（50）**：`bvp4c`、`bvp5c`、`bvpget`、`bvpinit`、`bvpset`、`bvpxtend`、`dblquad`、`dde23`、`ddeget`、`ddensd`、`ddesd`、`ddeset`、`decic`、`deval`、`fcnchk`、`inline`、`inlineeval`、`integral2`、`integral3`、`numjac`、`ode`、`ode113`、`ode15i`、`ode23s`、`ode23t`、`ode23tb`、`ode78`、`ode89`、`odeDelay`、`odeEvent`、`odeJacobian`、`odeMassMatrix`、`odeSensitivity`、`odeexamples`、`odeget`、`odephas2`、`odephas3`、`odeplot`、`odeprint`、`odeset`、`odextend`、`pdepe`、`pdeval`、`quad2d`、`quadgk`、`quadl`、`quadv`、`symvar`、`triplequad`、`vectorize`
- **`general`（39）**：`addPath`、`batchStartupOptionUsed`、`bench`、`calllib`、`depfunprophelper`、`echo`、`exit`、`finfo`、`import`、`inmem`、`isMATLABReleaseOlderThan`、`isstudent`、`java`、`javaaddpath`、`javaclasspath`、`javarmpath`、`libfunctions`、`libfunctionsview`、`libisloaded`、`libpointer`、`libstruct`、`loadlibrary`、`logo`、`matlab`、`matlabRelease`、`matlabpath`、`membrane`、`mexdebug`、`mexext`、`path2rc`、`perl`、`preferences`、`quit`、`setmcrappkeys`、`syntax`、`toolboxdir`、`type`、`unloadlibrary`、`usejava`
- **`datatypes`（38）**：`NaT`、`cast`、`celldisp`、`cellplot`、`configureDictionary`、`enumeration`、`eventfilter`、`events`、`eventtable`、`formattedDisplayText`、`function_handle`、`inferiorto`、`iscom`、`isenum`、`isfloat`、`isinteger`、`isinterface`、`isjava`、`isstruct`、`istabular`、`javaArray`、`javaMethod`、`javaMethodEDT`、`javaObject`、`javaObjectEDT`、`keyHash`、`keyMatch`、`leapseconds`、`methods`、`methodsview`、`properties`、`struct2cell`、`superiorfloat`、`superiorto`、`timeseries2timetable`、`timezones`、`ts2timetable`、`withtol`
- **`matfun`（37）**：`balance`、`cdf2rdf`、`cholupdate`、`condeig`、`condest`、`expm`、`expmv`、`funm`、`gsvd`、`hess`、`isbanded`、`ldl`、`logm`、`lsqminnorm`、`normest`、`normest1`、`ordeig`、`ordqz`、`ordschur`、`orth`、`pageeig`、`pageinv`、`pagelsqminnorm`、`pagenorm`、`pagepinv`、`pagesvd`、`planerot`、`polyeig`、`qrdelete`、`qrinsert`、`qrupdate`、`qz`、`rsf2csf`、`schur`、`sqrtm`、`svdappend`、`sylvester`
- **`sparfun`（36）**：`amd`、`bicg`、`bicgstab`、`bicgstabl`、`cgs`、`colamd`、`colperm`、`delsq`、`dissect`、`dmperm`、`equilibrate`、`etree`、`ichol`、`ilu`、`lsqr`、`minres`、`nested`、`numgrid`、`nzmax`、`qmr`、`rjr`、`spalloc`、`spaugment`、`spconvert`、`spfun`、`spparms`、`sprandn`、`sprandsym`、`sprank`、`svds`、`svdsketch`、`symamd`、`symbfact`、`symmlq`、`tfqmr`、`unmesh`
- **`matlab_sci`（35）**：`cdfepoch`、`cdfinfo`、`cdfread`、`cdfwrite`、`fitsdisp`、`fitsinfo`、`fitsread`、`fitswrite`、`h5create`、`h5readatt`、`hdf`、`hdf5`、`hdfan`、`hdfdf24`、`hdfdfr8`、`hdfh`、`hdfhd`、`hdfhe`、`hdfhx`、`hdfinfo`、`hdfml`、`hdfpt`、`hdfread`、`hdfv`、`hdfvf`、`hdfvh`、`hdfvs`、`nccreate`、`ncdisp`、`ncinfo`、`ncread`、`ncreadatt`、`ncwrite`、`ncwriteatt`、`ncwriteschema`
- **`polyfun`（35）**：`automesh`、`boundary`、`boundaryshape`、`convhull`、`convhulln`、`delaunay`、`delaunayn`、`dsearchn`、`griddata`、`griddatan`、`inpolygon`、`interp3`、`interpft`、`interpn`、`makima`、`mkpp`、`nsidedpoly`、`poly`、`polyarea`、`polybuffer`、`polydiv`、`polyshape`、`polyvalm`、`pwch`、`qhull`、`rectint`、`splncore`、`stlread`、`stlwrite`、`tsearchn`、`unmkpp`、`voronoin`、`xychk`、`xyzchk`、`xyzvchk`
- **`strfun`（32）**：`alphanumericBoundary`、`alphanumericsPattern`、`asFewOfPattern`、`asManyOfPattern`、`base2dec`、`caseInsensitivePattern`、`caseSensitivePattern`、`characterListPattern`、`count`、`dec2base`、`digitBoundary`、`extract`、`findstr`、`hex2num`、`isstr`、`letterBoundary`、`lineBoundary`、`lookAheadBoundary`、`lookBehindBoundary`、`maskedPattern`、`namedPattern`、`num2hex`、`optionalPattern`、`possessivePattern`、`regexptranslate`、`setstr`、`str2mat`、`strmatch`、`strread`、`strvcat`、`whitespaceBoundary`、`whitespacePattern`
- **`datafun`（27）**：`allbetween`、`clip`、`del2`、`detrend`、`fftw`、`fillmissing2`、`groupfilter`、`grouptransform`、`ischange`、`islocalmax`、`islocalmax2`、`islocalmin`、`islocalmin2`、`isuniform`、`kde`、`mape`、`nufft`、`nufftn`、`rmoutliers`、`smoothdata`、`smoothdata2`、`sortrowsc`、`subspace`、`summary`、`tail`、`topkrows`、`trenddecomp`
- **`elfun`（26）**：`acosd`、`acot`、`acotd`、`acoth`、`acsc`、`acscd`、`acsch`、`asec`、`asecd`、`asech`、`asind`、`atan2d`、`atand`、`cot`、`cotd`、`coth`、`cplxpair`、`csc`、`cscd`、`csch`、`nthroot`、`reallog`、`realpow`、`sec`、`secd`、`sech`
- **`specfun`（26）**：`airy`、`besselh`、`besseli`、`besselj`、`besselk`、`bessely`、`beta`、`betainc`、`betaincinv`、`betaln`、`cart2pol`、`cart2sph`、`ellipj`、`ellipke`、`erfc`、`erfcx`、`erfinv`、`expint`、`gammainc`、`gammaincinv`、`legendre`、`matchpairs`、`psi`、`rat`、`rats`、`sph2cart`
- **`lang`（20）**：`ParallelException`、`arguments`、`checkSyntacticWarnings`、`details`、`doclink`、`isprop`、`javachk`、`lasterr`、`lasterror`、`lastwarn`、`lists`、`message`、`metafunction`、`nargchk`、`parallel_function`、`precedence`、`script`、`spmd_feval`、`validateattributes`、`validatestring`
- **`elmat`（18）**：`anynan`、`compan`、`flipdim`、`freqspace`、`gallery`、`hadamard`、`hankel`、`hilb`、`invhilb`、`isequalwithequalnans`、`maxNumCompThreads`、`paddata`、`pascal`、`resize`、`rosser`、`trimdata`、`vander`、`wilkinson`
- **`ops`（13）**：`allunique`、`isapprox`、`numunique`、`pagectranspose`、`pagemldivide`、`pagemrdivide`、`paren`、`punct`、`subsindex`、`tensorprod`、`uminus`、`uniquetol`、`uplus`
- **`timefun`（11）**：`addtodate`、`calendar`、`date`、`eomdate`、`lweekdate`、`m2xdate`、`months`、`nweekdate`、`quarter`、`weeknum`、`x2mdate`
- **`(builtin-unnamed)`（5）**：`innerNamespaces`、`namespaceClasses`、`namespaceFunctions`、`pystringarray`、`restFunctionServices`
- **`indexing`（2）**：`listLength`、`substruct`
- **`randfun`（1）**：`RandStream`

### P1 · IO / 事件 / 平台集成 / 时间序列

> IO / 事件 / 平台集成 / 时间序列（`io` `iofun` `external` `xmlfun` `system` `timerfun` `serial*` `bluetooth` `iot` `networklib` `audiovideo` `authnz` `git` `project` `buildtool` `testframework` `codeanalysis` `codetools` `bigdata` `mapreduceio` `storage` `taskpool` `remotearray` `parallel` `oss` `mpm` `connector2` `dependency` `filesystem` `timeseries` `matlab_im*`）——脚本能用，但写不出真实工程流水线

合计 **253** 个未实现。

- **`codetools`（51）**：`DataTipUtilities`、`FilePathState`、`arrayviewfunc`、`checkcode`、`code2html`、`codetoolsswitchyard`、`commandhistory`、`commandwindow`、`commonplotfunc`、`convertSpreadsheetDates`、`convertSpreadsheetExcelDates`、`dbcont`、`dbdown`、`dbmex`、`dbquit`、`dbstep`、`dbstop`、`dbup`、`debug`、`edit`、`export`、`fixquote`、`functionhintsfunc`、`generateProfilerSelect`、`grabcode`、`imageview`、`initdesktoputils`、`m2struct`、`makemcode`、`mdbfileonpath`、`mdbpublish`、`mdbstatus`、`mlint`、`movieview`、`notebook`、`openvar`、`plotpickerfunc`、`profreport`、`profsave`、`profview`、`projdumpmat`、`publish`、`renameStructField`、`runreport`、`sharedplotfunc`、`snapnow`、`soundview`、`uiimport`、`value2CustomFcn`、`workspace`、`workspacefunc`
- **`io`（25）**：`createSymbolicLink`、`datastore`、`delimitedTextImportOptions`、`filePermissions`、`filesep`、`fixedWidthImportOptions`、`ftp`、`htmlImportOptions`、`imageDatastore`、`isSymbolicLink`、`isfilePathInclusive`、`jsonImportOptions`、`memmap_data_handle_holder`、`parquetwrite`、`readdictionary`、`readvars`、`recycle`、`sftp`、`spreadsheetDatastore`、`tabularTextDatastore`、`wordDocumentImportOptions`、`writedictionary`、`writestruct`、`xlsfinfo`、`xmlImportOptions`
- **`timeseries`（30）**：`simulinkts2ts`、`timeseries`、`tsAlignSizes`、`tsAnalyzeAbsTime`、`tsChkTime`、`tsIsDateFormat`、`tsIsSameTime`、`tsarrayFcn`、`tscollection`、`tsdateinterval`、`tsgetDateFormat`、`tsgetrelativetime`、`tsinterp`、`tsnaniqr`、`tsnanmax`、`tsnanmean`、`tsnanmedian`、`tsnanmin`、`tsnanmode`、`tsnanstd`、`tsnansum`、`tsnanvar`、`tsnewevent`、`tspnmatch`、`tsprctile`、`tspvformat`、`tssorttime`、`tsunitconv`、`utTrimNans`、`uttsget`
- **`audiovideo`（14）**：`VideoReader`、`VideoWriter`、`audiodevinfo`、`audiodevreset`、`audioplayer`、`audiorecorder`、`audiouniquename`、`avgate`、`avifinfo`、`aviinfo`、`prefspanel`、`sonify`、`sound`、`soundsc`
- **`external`（16）**：`clib`、`clibArray`、`clibConfiguration`、`clibConvertArray`、`clibIsNull`、`clibIsReadOnly`、`clibPublishInterfaceWorkflow`、`clibRelease`、`dotnetenv`、`enableNETfromNetworkDrive`、`jenv`、`py`、`pyenv`、`pyrun`、`pyrunfile`、`pyversion`
- **`iofun`（11）**：`callSoapService`、`createClassFromWsdl`、`createSoapMessage`、`daqread`、`deployprefdir`、`filemarker`、`home`、`parseSoapResponse`、`partialpath`、`urlread`、`urlwrite`
- **`authnz`（11）**：`getSecret`、`getSecretMetadata`、`importSecrets`、`isSecret`、`listSecrets`、`removeSecret`、`removeSecretMetadata`、`renameSecret`、`secretID`、`setSecret`、`setSecretMetadata`
- **`oss`（4）**：`beep`、`loadenv`、`matlabProcessID`、`memory`
- **`mpm`（8）**：`mpmAddRepository`、`mpmListRepositories`、`mpmRemoveRepository`、`mpmcreate`、`mpminstall`、`mpmlist`、`mpmsearch`、`mpmuninstall`
- **`parallel`（7）**：`canUseGPU`、`canUseParallelPool`、`parfeval`、`parfevalOnAll`、`parforOptions`、`ticBytes`、`tocBytes`
- **`codeanalysis`（6）**：`CodeCompatibilityAnalysis`、`analyzeCodeCompatibility`、`codeAnalyzer`、`codeCompatibilityAnalyzer`、`codeCompatibilityReport`、`codeIssues`
- **`serial`（5）**：`instrcb`、`instrfind`、`instrfindall`、`serial`、`seriallist`
- **`connector2`（4）**：`codegen`、`license`、`more`、`ver`
- **`serialport`（4）**：`serialExplorer`、`serialport`、`serialportfind`、`serialportlist`
- **`git`（3）**：`gitclone`、`gitinit`、`gitrepo`
- **`mapreduceio`（3）**：`gcmr`、`mapreduce`、`mapreducer`
- **`matlab_im`（1）**：`imformats`
- **`networklib`（3）**：`echotcpip`、`tcpclientfind`、`tcpipExplorer`
- **`project`（3）**：`currentProject`、`newCustomTask`、`openProject`
- **`bigdata`（2）**：`istall`、`tallrng`
- **`bluetooth`（2）**：`bluetooth`、`bluetoothlist`
- **`buildtool`（2）**：`buildplan`、`buildtool`
- **`iot`（2）**：`thingSpeakRead`、`thingSpeakWrite`
- **`testframework`（2）**：`runperf`、`testrunner`
- **`custom_package_repository_connection`（1）**：`addCustomPackageRepositoryConnection`
- **`dependency`（1）**：`dependencyAnalyzer`
- **`filesystem`（1）**：`findOneDriveSyncRootsOnMac`
- **`imagesci_utils`（1）**：`initializeMetadataStruct`
- **`matlab_images`（1）**：`Tiff`
- **`storage`（1）**：`matlabdrive`
- **`system`（1）**：`sysobjupdate`
- **`taskpool`（1）**：`backgroundPool`
- **`xmlfun`（1）**：`xslt`

### P2 · 图形 / GUI / 硬件支持包 / 内部工具

> 图形 / GUI / 硬件支持包 / 内部工具（其余子目录：`graphics` `uitools` `uicomponents` `charts` `appdesigner` `apps` `guide` `uiscopes` `images*` `hardware` `winfun` `datamanager` `helptools` 等）——TensorLab 用自研 SVG 渲染器，不追这些回调细节

合计 **659** 个未实现。

- **`graphics`（330）**：`PlottoolsSettings`、`abyss`、`addToolbarExplorationButtons`、`adddatadlg`、`addsubplot`、`alim`、`alpha`、`alphamap`、`annotation`、`axescheck`、`axtoolbar`、`axtoolbarbtn`、`bar3`、`bar3h`、`boxchart`、`brighten`、`bubblechart`、`bubblechart3`、`bubblecloud`、`bubblelegend`、`bubblelim`、`bubblesize`、`bwcontr`、`camdolly`、`cameramenu`、`cameratoolbar`、`camlight`、`camlookat`、`camorbit`、`campan`、`campos`、`camproj`、`camroll`、`camrotate`、`camtarget`、`camup`、`camva`、`camzoom`、`capturescreen`、`clabel`、`closereq`、`cmapeditor`、`cmpermute`、`colordef`、`colormapeditor`、`colormaplist`、`colornone`、`colstyle`、`comet`、`comet3`、`compass`、`compassplot`、`coneplot`、`constantplane`、`contourc`、`contours`、`contourslice`、`contrast`、`copygraphics`、`copyoptionsfcn`、`curl`、`cylinder`、`dataTipInteraction`、`datachildren`、`datatip`、`dateTickPicker`、`datetickstr`、`defaultItemHitCallback`、`defaulterrorcallback`、`deselectall`、`diffuse`、`disableDefaultInteractivity`、`divergence`、`doclick`、`dokeypress`、`domymenu`、`donutchart`、`doresize`、`editInteraction`、`ellipsoid`、`enableDefaultInteractivity`、`enableLegacyExplorationModes`、`enddrag`、`etreeplot`、`exportapp`、`exportgraphics`、`exportsetupdlg`、`feather`、`figcopytemplatelistener`、`figcopytemplatelistener_legacy`、`figtoolset`、`figureToolbarCreateFcn`、`figuredeletedlistener`、`figureheaderdlg`、`figurepalette`、`findall`、`findprinters`、`flag`、`fliplightness`、`fontname`、`fontsize`、`frame2im`、`gcbf`、`gcbo`、`gco`、`geoaxes`、`geobasemap`、`geobubble`、`geodensityplot`、`geolimits`、`geoplot`、`geoscatter`、`geotickformat`、`getFigureToolManager`、`getappdata`、`getcolumn`、`getcrosssection`、`getfigurefordesktopclient`、`getframe`、`getobj`、`getorcreateobj`、`getplotbrowserproptable`、`getplottool`、`getprinttemplate`、`getscribecontextmenu`、`getscribeobjectdata`、`getselectobjects`、`gplot`、`graymon`、`gtext`、`hasbehavior`、`hex2rgb`、`hgaddbehavior`、`hgbehaviorfactory`、`hgclose`、`hgconvertunits`、`hgdisp`、`hgexport`、`hgfeval`、`hggetbehavior`、`hggetdisp`、`hggroup`、`hgrc`、`hgsetdisp`、`hgtransform`、`hsv`、`im2frame`、`im2java`、`imapprox`、`interpstreamspeed`、`is2D`、`isappdata`、`ishghandle`、`ishold`、`isocaps`、`isocolors`、`isonormals`、`isosurface`、`isplotchild`、`javaAddLsnrsToFigure`、`javaGetHandles`、`jpropeditutils`、`legendcolorbarlayout`、`legendinfo`、`light`、`lightangle`、`lighting`、`linestyleorder`、`linkprop`、`makebars`、`makedisplaynames`、`makehgtform`、`meshz`、`middrag`、`moveaxis`、`movie`、`moviein`、`nebula`、`newplot`、`nexttile`、`num2ruler`、`objbounds`、`openFigure`、`openTextExtentService`、`openTextExtentServiceDebug`、`orderedcolors`、`orient`、`pagesetupdlg`、`panInteraction`、`parallelplot`、`pareto`、`parseparams`、`parseplotapi`、`pbaspect`、`pcolor`、`pie3`、`piechart`、`plotbrowser`、`plotchild`、`plotdoneevent`、`plotedit`、`plottoolfunc`、`plottools`、`plotutils`、`polar`、`polaraxes`、`polarbubblechart`、`polarregion`、`prepdrag`、`printdlg`、`printjob`、`printpreview`、`printtables`、`printtemplate`、`prism`、`propertyeditor`、`putdowntext`、`radiusregion`、`raincloudplot`、`rbbox`、`rectangle`、`reducepatch`、`reducevolume`、`refresh`、`refreshdata`、`regionZoomInteraction`、`regionpicker`、`removeToolbarExplorationButtons`、`rendererinfo`、`reset`、`resetplotview`、`rgb2hex`、`rgbplot`、`rlim`、`rmappdata`、`rose`、`rotate`、`rotate3d`、`rotateInteraction`、`rtickangle`、`rtickformat`、`rticklabels`、`rticks`、`ruler2num`、`rulerPanInteraction`、`saveFigure`、`scatterhistogram`、`scribealign`、`scribeccp`、`scribeclearmode`、`scribecursors`、`scribeeventhandler`、`scriberestoresavefcns`、`scribetextdlg`、`selectobject`、`setappdata`、`setprinttemplate`、`setscribecontextmenu`、`setscribeobjectdata`、`setupplotbrowser`、`shg`、`showplottool`、`shrinkfaces`、`sky`、`slice`、`smooth3`、`snaptogrid`、`specular`、`spinmap`、`spy`、`startscribeobject`、`startscribepinning`、`stem3`、`stream2`、`stream3`、`streamline`、`streamparticles`、`streamribbon`、`streamslice`、`streamtube`、`subvolume`、`surf2patch`、`surface`、`surfl`、`surfnorm`、`swarmchart`、`swarmchart3`、`tetramesh`、`tex`、`texlabel`、`theme`、`thetalim`、`thetaregion`、`thetatickformat`、`thetaticklabels`、`thetaticks`、`tiledlayout`、`tilenum`、`tilerowcol`、`treeplot`、`trimesh`、`trisurf`、`uiaxes`、`uicontextmenu`、`uicontrol`、`uimenu`、`usev6plotapi`、`validatecolor`、`vertexpicker`、`vga`、`viewmtx`、`violinplot`、`vissuite`、`volumebounds`、`voronoi`、`waterfall`、`white`、`whitebg`、`xregion`、`xsecondarylabel`、`yregion`、`ysecondarylabel`、`yyaxis`、`zoomInteraction`、`zscale`、`zsecondarylabel`、`ztickangle`、`ztickformat`、`zticklabels`、`zticks`
- **`uitools`（105）**：`activateuimode`、`align`、`allchild`、`awtcreate`、`awtinvoke`、`btndown`、`btngroup`、`btnicon`、`btnpress`、`btnresize`、`btnstate`、`btnup`、`clipboard`、`cshelp`、`dialog`、`disableLegacyPadding`、`dragrect`、`editmenufcn`、`enableLegacyPadding`、`errordlg`、`export2wsdlg`、`figflag`、`fignamer`、`filemenufcn`、`findfigs`、`getDefaultFigurePosition`、`getDefaultFigureUnits`、`getpixelposition`、`getptr`、`getstatus`、`getuimode`、`ginput`、`guidata`、`guihandles`、`hasuimode`、`helpdlg`、`helpmenufcn`、`icondisp`、`inputdlg`、`insertmenufcn`、`inspect`、`isactiveuimode`、`javacomponent`、`listdlg`、`listfonts`、`makemenu`、`menu`、`menulabel`、`movegui`、`msgbox`、`overobj`、`popupstr`、`propedit`、`questdlg`、`remapfig`、`selectmoveresize`、`setpixelposition`、`setptr`、`setstatus`、`tabdlg`、`textwrap`、`tipoftheday`、`toolsmenufcn`、`uialert`、`uibuttongroup`、`uiclearmode`、`uiconfirm`、`uicontainer`、`uiexportdlg`、`uifigure`、`uiflowcontainer`、`uigetmodemanager`、`uigetpref`、`uigettool`、`uigettoolbar`、`uigridcontainer`、`uiload`、`uimode`、`uiopen`、`uipanel`、`uiprintdlg`、`uiprogressdlg`、`uipushtool`、`uirestore`、`uiresume`、`uisave`、`uisetcolor`、`uisetfont`、`uisetpref`、`uistack`、`uisuspend`、`uitab`、`uitabgroup`、`uitoggletool`、`uitoolbar`、`uitoolfactory`、`uiundo`、`uiwait`、`usejavacomponent`、`viewmenufcn`、`waitfor`、`waitforbuttonpress`、`warndlg`、`winmenu`、`wizard`
- **`demos`（76）**：`AgeVerificationCallback`、`ageCheckCB`、`ardemo`、`bucky`、`codec`、`cplxdemo`、`cplxgrid`、`cplxmap`、`cplxroot`、`cruller`、`dongarra`、`earthmap`、`evalmcw`、`fibodemo`、`fifteen`、`fitfun`、`fitoutputfun`、`flow`、`graf2d`、`graf2d2`、`graf3d`、`hndlaxis`、`hndlgraf`、`hourlyPanelRadiation`、`humps`、`imagedemo`、`imageext`、`imagesAndVideo`、`imtext`、`klein1`、`knot`、`labeldtips`、`life`、`logodemo`、`makeshow`、`makevase`、`modes`、`penny`、`quivdemo`、`runAndTimeOps`、`solarCorrection`、`soma`、`somasols`、`spharm2`、`spiral`、`spypart`、`ssdisp`、`sshow`、`ssinit`、`sspause`、`superquad`、`tabChangedCB`、`teapotGeometry`、`teapotdemo`、`tori4`、`transpdemo`、`travel`、`truss`、`tube`、`uitabledemo`、`vibes`、`volvec`、`watchoff`、`watchon`、`wernerboy`、`why`、`wrldtrv`、`xpbombs`、`xpklein`、`xppage`、`xpquad`、`xpsound`、`xpsubplt`、`xptext`、`xycrull`、`xyklein`
- **`hardware`（26）**：`adis16505`、`adxl345`、`arduinoExplorer`、`bmi160`、`bmp280`、`bno055`、`hts221`、`icm20948`、`lis3dh`、`lps22hb`、`lsm303c`、`lsm6ds3`、`lsm6ds3h`、`lsm6dsl`、`lsm6dsm`、`lsm6dso`、`lsm6dsr`、`lsm9ds1`、`mag3110`、`mma8652`、`mobiledev`、`mobiledevlist`、`mpu6050`、`mpu9250`、`raspberryPiResourceMonitor`、`readMobileSensorData`
- **`uicomponents`（25）**：`uibutton`、`uicheckbox`、`uicolorpicker`、`uidatepicker`、`uidropdown`、`uieditfield`、`uigauge`、`uigridlayout`、`uiheading`、`uihtml`、`uihyperlink`、`uiimage`、`uiknob`、`uilabel`、`uilamp`、`uilistbox`、`uiradiobutton`、`uislider`、`uispinner`、`uistyle`、`uiswitch`、`uitextarea`、`uitogglebutton`、`uitree`、`uitreenode`
- **`winfun`（22）**：`actxGetRunningServer`、`actxcontrol`、`actxcontrolcreateproperty`、`actxcontrollist`、`actxcontrolselect`、`actxserver`、`comserver`、`ddeadv`、`ddeexec`、`ddeinit`、`ddepoke`、`ddereq`、`ddeterm`、`ddeunadv`、`enableservice`、`eventlisteners`、`isevent`、`registerevent`、`regmatlabserver`、`unregisterallevents`、`unregisterevent`、`winopen`
- **`charts`（16）**：`ezcontour`、`ezcontourf`、`ezgraph3`、`ezmesh`、`ezmeshc`、`ezplot`、`ezplot3`、`ezpolar`、`ezsurf`、`ezsurfc`、`fimplicit`、`fimplicit3`、`fmesh`、`fplot`、`fplot3`、`fpolarplot`
- **`helptools`（15）**：`builddocsearchdb`、`demo`、`doc`、`docsearch`、`echodemo`、`helpbrowser`、`helpdesk`、`helpwin`、`info`、`lookfor`、`openExample`、`patchdemoxmlfile`、`support`、`web`、`whatsnew`
- **`images`（3）**：`checkOneDriveFileAvailability`、`imtile`、`isnitf`
- **`guide`（6）**：`actxproxy`、`gui_mainfcn`、`guide`、`guidefunc`、`guidemfile`、`guideopts`
- **`datamanager`（4）**：`basicfitdatastat`、`brush`、`linkdata`、`linkplotfunc`
- **`mathvalidator`（4）**：`mustBeBetween`、`mustBeMatrix`、`mustBeRow`、`mustBeSorted`
- **`appdesigner`（3）**：`appdesigner`、`convertToGUIDECallbackArguments`、`mlappfinfo`
- **`configtools`（3）**：`addpref`、`rmpref`、`settings`
- **`images_nongraphics`（3）**：`cmunique`、`dither`、`rgb2ind`
- **`optimfun`（3）**：`optimplotfunccount`、`optimplotfval`、`optimplotx`
- **`apps`（1）**：`mlappinstallfinfo`
- **`datatools`（1）**：`Backend`
- **`filebrowser`（1）**：`filebrowser`
- **`findfiles_ui`（1）**：`openFindfiles_uiDebug`
- **`helptools_js`（1）**：`evalMatlabColon`
- **`htmlviewer`（1）**：`htmlviewer`
- **`indentcode`（1）**：`indentcode`
- **`pathtool`（1）**：`pathtool`
- **`toolbox_packaging`（1）**：`mltbxfinfo`
- **`uiscopes`（1）**：`uitimescope`

---

## 六、复现命令（自包含，不依赖本任务的临时脚本）

### 6.1 MATLAB 侧（每次 `matlab -batch` 冷启动约 4 分钟）

```matlab
% mlab_enum.m —— 文件枚举 + 文档 TOC 枚举（关键片段）
root = fullfile(matlabroot, 'toolbox', 'matlab');
d = dir(fullfile(root, '**', '*.m'));
% 排除：Contents.m；路径段 private / examples / helptools；@ 或 + 开头的目录
rel = replace(erase(fullfile(d(k).folder, d(k).name), [root filesep]), filesep, '/');
segs = strsplit(rel, '/');   % segs{1} 即分类子目录
[~, nm] = fileparts(d(k).name);   % nm 即函数名

xml   = fileread(fullfile(matlabroot, 'help', 'matlab', 'helpfuncbycat.xml'));
names = unique(regexp(xml, '<name>([^<]+)</name>', 'tokens'));
for k = 1:numel(names)   % 逐个复核：e = exist(n); b = exist(n,'builtin'); w = which(n)
end
```

```matlab
% mlab_methods.m —— 核心类方法表（补回 TOC 漏掉的算子函数整类）
cls = {'double','single','int8','uint8','int16','uint16','int32','uint32','int64','uint64', ...
       'logical','char','string','cell','struct','function_handle','table','timetable', ...
       'datetime','duration','calendarDuration','categorical','dictionary','containers.Map','graph','digraph'};
allj = {};  for k = 1:numel(cls), try, allj = [allj; methods(cls{k})(:)]; catch, end, end
names = unique(allj);   % 352
% 再用 0 参 try/catch 判定「能否裸调用」：报「未定义 / 输入参数的数目不足」= 纯方法，剔除
```

### 6.2 TensorLab 侧（全部只读）

```bash
# 宿主命令注册表（6 个）
grep -n "fn name(&self) -> &'static str {" -A2 crates/tl-toolbox/src/lib.rs

# 自写 m 函数（118 个）
find toolbox -name '*.m' -not -path 'toolbox/+sic*' -not -path '*/private/*'
```

```matlab
% kernel 探针：40 个名字一批，独立进程执行（预编译二进制，只读）
names = {'abs','acos','zeros', ...};
for i = 1:numel(names)
  nm = names{i};
  try,   h = str2func(nm); h(); fprintf('%s\tNOERROR\n', nm);
  catch, fprintf('%s\tCAUGHT\t%s\n', nm, err.message); end
end
```

```bash
"/f/软件开发/TensorLab/target/debug/tensorlab.exe" run <batch>.m
# 判定：消息以 "Undefined function:" 开头 => 未实现；否则算已实现（参数不足/成功都算在）
```

### 6.3 本表自检数字

| 自检项 | 结果 |
|---|---|
| 候选并集行数 | 2214 |
| 本表数据行数 | 2214（差值 0；见 `RUN_REPORT.md` §2） |
| 抽样复跑 | 20 例（12 未实现 + 8 已覆盖）全部与表格一致；见 `RUN_REPORT.md` §3 |
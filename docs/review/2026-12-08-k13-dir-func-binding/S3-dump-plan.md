# TL-K13 S3 只读 dump — 方案（未施工，待 Leader 放行构建窗口）

- 执行人：numeric-core-lead
- 状态：**方案已定、一行未改、未构建**。等 runtime-lead 的 `session\run.rs` 改动 + 构建完成，起前另报。
- 目的：把「`n` 命中 B 表哪个函数」从**不可判**变成**可判**。这是**加尺子**，不是改尺子——dump 全部关在环境变量后面，同一次构建的 exe 可以 dump 开/关各跑一遍做对照。

---

## 1. 两个 dump 点（同一文件，两处插入）

落点文件：`third_party\runmat\runmat-vm\src\interpreter\runner.rs`（唯一被改文件）

### D1 — 每个执行单元启动时打印自己的函数表（给出「单元 → 槽位 → 函数名」）

锚点：`runner.rs:639` 之后（`let function_registry = Arc::new(bytecode.function_registry());`）

```rust
// K13 DUMP (read-only diagnostic; enabled only by env K13_DUMP)
if std::env::var_os("K13_DUMP").is_some() {
    let caller_sid = bytecode.source_id;
    for (id, f) in function_registry.functions.iter() {
        eprintln!(
            "K13DUMP TABLE unit={} slot={} func={} src={}",
            caller_sid.0,
            id.0,
            f.display_name,
            f.source_id.map(|s| s.0.to_string()).unwrap_or_else(|| "-".to_string())
        );
    }
}
```

字段依据（同一文件内已在用，不改结构）：`function_registry.functions.values()`、`function.source_id`、`function.display_name`、`function.function.0`（`runner.rs:693-704`）；`bytecode.source_id`（`runner.rs:634`）。
**风险点（施工前必须实读确认）**：`SourceId` 是否为 `.0` 可读、`function_registry.functions` 的键是否就是 `FunctionId`。若不成立，只改打印语句取字段的方式——**不动任何数据结构**。

### D2 — 句柄调用时打印「要调哪个 id、在本单元是否命中、命中到谁」

锚点：`runner.rs:651-658`（闭包内 `let local_function = function_registry.get(...).is_some();` 之后）

```rust
// K13 DUMP (read-only diagnostic; enabled only by env K13_DUMP)
if std::env::var_os("K13_DUMP").is_some() {
    let callee = function_registry
        .get(runmat_hir::FunctionId(function))
        .map(|f| f.display_name.clone())
        .unwrap_or_else(|| "-".to_string());
    eprintln!(
        "K13DUMP CALL unit={} id={} local={} callee={}",
        caller_sid, function, local_function, callee
    );
}
```

（`caller_sid` 需在闭包外先 `let caller_sid = bytecode.source_id;` 捕获；若 `SourceId` 非 `Copy` 则改为 `.clone()`。）

### 为什么这两点够
- D1 给出「每个单元的完整函数表」⇒ 拿到 `n` 后能**直接查 B 表第 n 槽是谁**，不需要猜。
- D2 给出「这次 `fun(x)` 请求的 id 是多少、是否在本单元命中」⇒ 与 D1 交叉即可判定「命中错函数」还是「穿过 fallback 走名字解析」。
- 两点都用 `eprintln!`（stderr），**不污染 stdout**，与既有 stdout 字节口径不冲突（84/94/76/181 B 四态仍可机检）。

---

## 2. 构建与产物纪律（照 Leader 四条件执行）

| 项 | 落法 |
|---|---|
| 构建排队 | 等 runtime-lead `session\run.rs` 那轮构建完成；**起前报 Leader**，不并跑 |
| 并行度 | `-j 1` |
| 禁碰 | `CARGO_PROFILE_*_DEBUG` / `_STRIP` / `_LTO` 一律不改 |
| 形态 | detached（WMI `Win32_Process Create`）+ `done.txt`，退码用**前置重定向** `>>"%DONE%" echo EXIT=%ERRORLEVEL%`（坑 46） |
| 窗口内取证 | 只看 target 产物**存在性 / mtime / 字节**，不取哈希指纹 |
| dump exe 去向 | 构建后立刻**拷出**到 `.tmp\k13\s3\dump\tensorlab-k13dump-<sha8>.exe`；**不进** `target\artifacts\`、**不进** exe 台账、**不作**任何基座或验收产物 |
| 判数 | 一律 UTF-8 直读落盘字节（坑 48 / 坑 50），不看控制台回显 |

---

## 3. 逐文件登记表（施工时填，前后三元组 = 字节 / LF数 / sha256）

| 文件 | 改前（字节 / LF / sha） | 改后（字节 / LF / sha） | 改动行号 | 回退方式 |
|---|---|---|---|---|
| `third_party\runmat\runmat-vm\src\interpreter\runner.rs` | **92,170 B / 2,258 LF / `22C529FBBDF8B614EAE429E97196881DB5C4BE32035406890EAB07F213119C6A`**（mtime `2026-12-07 20:18:16.560`；备份已落 `.tmp\k13\s3\runner.rs.before`，与源 `BYTE_EQUAL=True`） | 待填（施工时） | D1 + D2 两处（纯插入，不改既有行） | `.tmp\k13\s3\runner.rs.before` 覆盖回写，sha 必须逐字节相等 |

**回退验收（三项全绿才算完）**：
1. `runner.rs` sha 与改前相等（`BYTE_EQUAL=True`）；
2. `git status` 等价检查不可用（vendored 无 `.git`）⇒ 用目录级 sha 清单对比代替，仅登记该文件；
3. 回退后**重建一次**确认能编过（`cargo build -p tl-cli --bin tensorlab -j 1`），并记录新 `target\debug\tensorlab.exe` 的存在性/mtime（不取指纹）。

---

## 4. 已经是可跑的配套件（不需要构建）

| 件 | 路径 | 现状 |
|---|---|---|
| 13 格标定驱动器 | `.tmp\k13\s3\run_calibration.ps1` | 已写；对 13 个目录逐格跑、落 stdout/stderr 原始字节、统计 `K13DUMP TABLE`/`CALL` 行数、输出 `calibration_<tag>.tsv` |
| dump 解析器 | `.tmp\k13\s3\parse_dump.ps1` | 已写；UTF-8 直读，`K13DUMP` 行 → `kind/unit/id/local/name/src` TSV |
| 解析器自测 | `.tmp\k13\s3\selftest\` | **已通过**：`sample_table`(4 行 TABLE) / `sample_miss`(1 行 CALL，`id=3 local=true callee=simulannealbnd`) / `sample_empty`(0 行) |
| 13 格目录 | `.tmp\k13\{min,k1,k2,k3,k4,ksa,kw1,trace1,trace2,ord4z,idshift,idshift3,full}` | 已建，S1 已用同一批目录取证 |

> 自测过程中踩到一个静默坑并已登记为 kernel-notes **坑 50**：`.ps1` 里写中文注释（文件存 UTF-8）会让**下一条语句整条消失**，脚本不报错、输出全 0。A/B 对照：含中文注释 `text_len=0 matched=0`；删掉注释 `text_len=194 matched=4`。故本轮所有 `.ps1` 一律纯 ASCII。

---

## 5. 标定完成后怎么判（判据，先写下来防事后改口）

对 13 个目录，逐格产出 `(单元表, 调用行)`，然后：

1. 若 **D2 的 `local=true` 且 `callee` ≠ `fnA`** ⇒ 证实「裸 id 命中 B 表错误槽位」；
2. 若 **`local=false`** ⇒ 说明该次调用走出了本单元，须检查是否落到 `previous_invoker`（跨单元链），届时改判为「跨单元链上的 id 语义混淆」；
3. 若 **`callee` = `fnA` 但仍失败** ⇒ 机制判断错误，**回头推翻 §6.2 假设**，不得将就解释；
4. 只有 1/2 任一条成立，才谈修法（句柄带 `(unit/source, id)` vs 调用点回落名字解析）。
5. 修法若触及 `instr.rs` 指令字段/编码（MIR 可见变更）⇒ **先报 Leader**（L3 编译器与 JIT 两侧都会动）；触及 §5 冻结契约 ⇒ 升版本 + CHANGELOG 再谈。

---

## 6. 非当事人复核（Leader 条件一）

绑定语义一旦改，`runmat-vm` 是 L3–L5 全部代码的执行底座 ⇒ 任何**修法**（不是 dump）必须：
1. 由 **runtime-lead 做非当事人复核**；
2. 跑**全量**脚本，不得只看 `ga` / `simulannealbnd` 两格；
3. 复核结论与我的自证**分开写**，不合并成一段。

---

## 7. §1「风险点（施工前必须实读确认）」已消解——字段契约代码级核实（2026-12-09 00:1x，纯读，未改任何文件、未构建）

原风险点两条（`SourceId` 是否 `.0` 可读、`functions` 键是否 `FunctionId`）。已逐条读源码坐实，**不需要在施工时试错**：

| 待确认项 | 结论 | 证据（文件:行） |
|---|---|---|
| `FunctionId` / `SourceId` 定义位置 | 定义在 **`runmat-types`**，由 `local_id!` 宏生成新类型；`runmat-hir` 只是 `pub use` 转出 | `runmat-hir\src\ids.rs:1-3`（`pub use runmat_types::{… FunctionId, … SourceId …}`）；`runmat-types\src\identity\local.rs:3-9`（`macro_rules! local_id { … pub struct $name(pub usize) }`）、`:13` `local_id!(FunctionId)`、`:19` `local_id!(SourceId)` |
| `.0` 是否可读 | **可读**（`pub usize`），且 `Debug + Copy + Clone + Eq + Hash` 全部 derive | 同上 `local.rs:5-8`；`runner.rs:701` 已在用 `function.function.0` |
| `functions` 的键类型 | **`FunctionId`**（`HashMap<FunctionId, FunctionBytecode>`，字段 `pub`） | `runmat-vm\src\bytecode\program.rs:129-135` |
| `FunctionBytecode` 取名字/来源 | `display_name: String`、`source_id: Option<SourceId>`（`FunctionRegistry::new` 内 `function.display_name.clone()` / `if let Some(source_id) = function.source_id` 直接取用） | `program.rs:145-147` |
| 额外可用字段 | `names: HashMap<String, FunctionId>`（**同名首 id 胜出**：`names.entry(display_name).or_insert(id)`，按 `id.0` 升序遍历）⇒ 同名多槽时 `resolve_name` 只返回最小 id，这本身是可取证的一条副线索 | `program.rs:132,141-145,162-164` |
| `bytecode.source_id` | 可读且已在用（`replace_current_source_id(bytecode.source_id)`），`Copy`（`)` 直接按值传） | `runner.rs:633-634` |
| D2 的 `caller_sid` 捕获 | `SourceId` 为 `Copy` ⇒ **不需要 `.clone()`**，闭包外 `let caller_sid = bytecode.source_id;` 即可 | `local.rs:6`（derive Copy） |

⇒ §1 的两段代码**按原样即可编译**，D2 注释里「若 `SourceId` 非 `Copy` 则改 `.clone()`」一句作废。

**一处打印侧改进（仍属「不改结构」）**：`HashMap` 迭代顺序在 Rust 里不稳定（每进程随机种子），D1 输出的行序会抖。为使 dump **可复现、可逐行 diff**，D1 改为先收 `id.0` 再排序输出（仅排序打印，不动 registry）：

```rust
// K13 DUMP (read-only; env-gated)
if std::env::var_os("K13_DUMP").is_some() {
    let caller_sid = bytecode.source_id;
    let mut rows: Vec<_> = function_registry.functions.iter().collect();
    rows.sort_by_key(|(id, _)| id.0);
    for (id, f) in rows {
        eprintln!(
            "K13DUMP TABLE unit={} slot={} func={} src={}",
            caller_sid.0, id.0, f.display_name,
            f.source_id.map(|s| s.0.to_string()).unwrap_or_else(|| "-".to_string())
        );
    }
}
```

---

## 8. 加强后的「非干涉」自检（把 §1 结尾那句话变成可机检的硬条件）

instrumentation 只在 `K13_DUMP` 打开时向 **stderr** 打印，**stdout 必须逐字节不变**。已有 13 格基线（S1 采集，冻结 exe `C6BAF980…`）可当尺子：

| 症状 | 基线条数 | 基线 stdout sha256（前 8 位） |
|---|---|---|
| `NotEnoughInputs` | 84 B | `7ED0B8F0…` |
| 正确解 | 94 B | `BC1CF85A…` |
| `minus:SizeMismatch` | 181 B | `A7B00497…` |
| `Matrix must be square` | 76 B | `FA8484CD…` |

**闸门**：dump exe 上 `K13_DUMP=1` 与 `K13_DUMP` 未设各跑同一格，**stdout 字节数与 sha 必须相等**。任一格不等 ⇒ 说明 instrument 改了行为（或构建本身来自不同源码状态）⇒ **立即停手、不改判据、不解释成「dump 副作用」**，回退后重来。
**同时明确不可用作判据的**：stderr 的**字节级**跨格比较（行序虽已排序、但重定向时机与缓冲可能不同）；stderr 只能按解析后的 `(kind,unit,slot/local,func/callee,src)` **集合**比较。

---

## 9. 等待日志（每次被窗口条件挡住时追加一行，不改上面任何结论）

- `2026-12-09 00:11:59`：实测 `Get-Process cargo,rustc,tensorlab` **无任何进程**（exit 0，空表）。**不据此自启窗口**——Leader 条件是「排在 runtime-lead 那轮 `session\run.rs` 构建之后，起前报我」。本轮仍未改代码、未构建。
- 同刻：`send_message`→`team-leader` 连续失败（`to=` 3 次、`targets=` 1 次、其中含 ~120 字短条 1 次）⇒ 判为**通道/收件人不可用**，非长度或内容问题；按 HITT 停止重试，状态一律落到本文件与 `REPORT.md`。

---

## 10. 配套件自测（2026-12-09 00:2x，不构建、未改仓库源码）

标定驱动器 `.tmp\k13\s3\run_calibration.ps1` 在**冻结 exe `C6BAF980…`** 上以 plain 模式实跑 13 格，一次跑出两个自测结论。

### 10.1 修掉两个「静默」缺陷（都会让 S3 判数无声失效）

| # | 缺陷（旧版） | 后果 | 修法 |
|---|---|---|---|
| 1 | dump 行在 **stderr**（`eprintln!`），旧脚本却解析 **stdout** 文本 | `dumpTable/dumpCall` 恒为 `0`，看起来像「dump 没生效」，实际是取错流 | 改解析 stderr；同时把 dump 行排序后取**集合 sha**（`errSetSha`）以便跨次复现比对 |
| 2 | 默认参数值写了 CJK 绝对路径 | PS 5.1 按 ANSI 读源码 ⇒ 路径被改写 ⇒ 13 格**全部 `MISSING_DIR`，退出码 0、不报错** | 默认 `Root` 改为空，运行时由 `$PSScriptRoot` 反推；整份脚本 **0 个非 ASCII 字节** |

第 2 条已登记为 kernel-notes **坑 51**（坑 50 的危害面被低估：非 ASCII 不只是注释，**字符串字面量也会被改写**）。脚本终值：`5,942 B / 非 ASCII=0 / sha256 10322B381D1F1C95F14F9BF17CA38C9B75EAC200D377D47D644FBEF9686FDD25`。

### 10.2 plain 模式 13 格实跑 = 对 S1 矩阵的**独立第二次复现**

命令：`powershell -NoProfile -ExecutionPolicy Bypass -File run_calibration.ps1 -Exe <冻结副本> -ExpectSha C6BAF980… -Tag plain -TimeoutMs 90000`（脚本内先校 exe sha，不符即 `throw`）。

| 格 | exit | outB | shaMatch(对冻结基线表) | ms |
|---|---|---|---|---|
| min / k1 / k2 / ksa / kw1 / trace2 / idshift3 | 0 | 84 | **YES** ×7 | 651–1130 |
| k3 / full | 0 | 94 | **YES** ×2 | 11,389 / 11,474 |
| k4 / trace1 / idshift | 0 | 181 | **YES** ×3 | 654–708 |
| ord4z | 0 | 76 | **YES** ×1 | 678 |

汇总：`GATE all_stdout_sha_match_baseline=True`，13/13 全等；`dumpTable=0 dumpCall=0`（plain 模式应当如此）。产物 `.tmp\k13\s3\calibration_plain.tsv` + `out_plain\<cell>.stdout.bin / .stderr.bin`。

**意义（不许说过头）**：这是**同一 exe、同一批目录**上的第二次独立运行，四态 stdout 逐字节复现 ⇒ ① 四态基线可当 §8 闸门的尺子；② 后续 dump exe 的 stdout 只要跑偏一格就是 instrument 或构建状态出了问题，**不解释成「dump 副作用」**。它**不**证明任何关于 dump 的结论——dump 尚未构建。

### 10.3 窗口打开后的执行顺序（一条命令序列，避免临场发挥）

1. 报 Leader 拿窗口（阻塞点，通道恢复后第一件事）；
2. `-j 1` + detached 构建 dump exe（`done.txt` 前置重定向），窗口内只看存在性/mtime；
3. 立即把 exe 拷出到 `.tmp\k13\s3\dump\`，**不进** `target\artifacts\`、**不进**台账；
4. `run_calibration.ps1 -Tag dump -Dump` ⇒ 13 格；`GATE` 必须 `True`（否则按 §8 停手）；
5. `parse_dump.ps1` 逐格解析 `out_dump\*.stderr.bin` ⇒ `(unit, slot, func, src)` 与 `(id, local, callee)`；
6. 按 §5 判据下判；`local=false` / `callee=fnA` 两种情形都按预案改判或推翻；
7. 回退 `runner.rs`（sha 相等）+ 重建一次（只记存在性/mtime）⇒ 删 dump exe 之外的临时件，**树上不留未验证改动**。

---

## 11. 状态流水（追加式，只记事实与时间，不改上面结论）

- `2026-12-09 00:11:59` 无 `cargo/rustc/tensorlab` 进程；**不据此自启窗口**。
- `2026-12-09 00:2x` 标定驱动器修两个静默缺陷后 plain 13 格全绿（§10.2）；`runner.rs` 改前备份 `92,170 B / 2,258 LF / 22C529FB…`（`BYTE_EQUAL=True`），登记表 §3 已填改前三元组。
- `2026-12-09 00:3x` **出站消息全断**：`send_message`→`team-leader` 失败 6 次（`to=`×5、`targets=`×1，含 ~120 字短条），→`runtime-lead` 失败 1 次（同一报错）⇒ 判为**我的出站通道整体不可用**，非收件人单个问题。按 HITT 停止重试；**状态一律落 `REPORT.md` / 本文件 / `kernel-notes.md` / `gaps.md`**，不走消息。
- `2026-12-09 00:3x` `REPORT.md` 追加 **§12 修法路线图**（命门四处锚点 + A/B/C/D 四条路线代价与报批点 + 「先止血后根治」建议 + 明确未验收）：`27,364 B / 333 行B / 670FDFAC…`。**仍未施工任何路线。**
- 阻塞点未变：**只差 Leader 放行 S3 构建窗口**；通道恢复后第一件事就是发窗口请求。

---

## 12. 预登记：dump 之前先把「应该看到什么」写死（防事后凑解释）

### 12.1 现有 13 格按「入口目录里**真正带 `function` 声明**的文件数 / `fnA` 的序号」重排

统计方式：对每格目录，`Get-ChildItem *.m` 按**文件名排序**，只保留含 `^\s*function\b` 的文件，取每文件首个函数名（产物 `.tmp\k13\s3\predicted_fns.tsv`，纯文件系统统计、无构建）。

| 格 | 带声明文件数 | `fnA` 序号 | 声明序列（文件名序） | 实测症状 |
|---|---|---|---|---|
| min | 1 | 0 | fnA | NEI |
| k1 | 2 | 0 | fnA,pad01 | NEI |
| ksa | 2 | 0 | fnA,zam_sa | NEI |
| kw1 | 2 | 0 | fnA,zaw1 | NEI |
| trace2 | 2 | 0 | fnA,t01 | NEI |
| idshift3 | 2 | **1** | aa01,fnA | NEI |
| k2 | 3 | 0 | fnA,pad01,pad02 | NEI |
| idshift | 3 | **2** | aa01,aa02,fnA | **SM** |
| k3 | 4 | 0 | fnA,pad01,pad02,pad03 | **OK** |
| full | 4 | 0 | fnA,zam_sa,zaw1,ztry | **OK** |
| ord4z | 4 | **2** | aa01,aa02,fnA,pad01 | **MP** |
| k4 | 5 | 0 | fnA,pad01..04 | **SM** |
| trace1 | 5 | 0 | fnA,t01..t04 | **SM** |

（NEI=`NotEnoughInputs` 84 B；OK=正确解 94 B；SM=`minus:SizeMismatch` 181 B；MP=`Matrix must be square` 76 B）

### 12.2 这张表**已经证伪**的一条简化假设

- 「句柄 id 恒为 `fnA` 的槽位号 ⇒ 只看 id 就够」：**不成立**。`min/k1/k2/k3/k4` 的 `fnA` 序号**全是 0**（若槽位即序号，则 id 全相同），但症状分别是 NEI/NEI/NEI/**OK**/**SM** 三种 —— 同一 id 走出三种结果 ⇒ **单靠 id 无法解释，必须靠 D1（单元表）交叉**。
- 同时它支持另一条（待 dump 验证）：决定症状的是**执行期那个单元的函数表内容/长度**，而不是目录里 `.m` 的个数。证据：`full` 目录现有 **23 个 `.m`**，但**只有 4 个含 `function` 声明**（`fnA,zam_sa,zaw1,ztry`）；它和 `k3`（4 个、`fnA` 序号 0）**都正确**，而 `.m` 个数不同的 `min(4 个 .m，仅 1 个函数)` 失败。⇒ 「`.m` 个数污染」这一说法**必须改写成「合并单元里**函数**的集合/序位」**，否则会被 `full` 当场反证。
- 这条也顺手解释了本日 `.tmp\k13\full` 从 21 个 `.m` 变 23 个后 stdout 仍逐字节不变：新增的是**脚本**（不含 `function` 声明），不进合并单元。

### 12.3 dump 到手后必须逐条回答的四个问题（答不出就是没测到）

1. `fnA` 在被调单元（执行期命中）的 id 是几？与 §12.1 的序号是否一致？不一致 ⇒ 说明合并单元的排序口径与我假设不同，先修口径再下判。
2. `local=true` 还是 `false`？`local=true` 且 `callee≠fnA` ⇒ 命中错槽成立（§5 判据 1）。
3. 四类症状对应的 `(id, callee)` 是否**各不相同**？若 NEI 三格 `callee` 相同而 k3/k4 不同 ⇒ 与「同一 id 三种结果」矛盾，须重查。
4. `callee` 名字是否落在 `toolbox\optim_batch` 的某个函数上（若是，说明错绑目标可定位到具体 `.m`，修法就能落到具体边界）。

---

## 13. 状态流水（续）

- `2026-12-09 00:38:38` 第 8 次通道探活 → 仍 `Failed to send message to 'team-leader'`。**结论固化：我的出站通道整体不可用**（leader 6 次 + runtime-lead 1 次 + 本条第 8 次，同一报错）。不再以 10 分钟为周期重复探测；下次触发条件 = 收到 Leader/runtime-lead 的任一新消息（那即证明通道恢复）。
- `2026-12-09 00:4x` `docs\gaps.md` K13 行追加 **2026-12-09 口径修正**（把「判别量 = `fnA` 落到第几槽」改述为「执行期单元函数表内容/长度 **×** 句柄槽号」共同决定；并把「合并进单元的是含 `function`/`classdef` 声明的文件、与 `.m` 个数无关、`.m` 计数一律不得作判据」写死）。`gaps.md` 终值 `106,317 B / 251 行B / 13A53BC4…`，K13/K14/K24 行均在。
- 阻塞点仍未变：**只差 Leader 放行 S3 构建窗口**。本轮未构建、未改 `runner.rs`。
- `2026-12-09 00:39:21` **实测有构建在跑**：`cargo` pid 6396（StartTime `00:32:47`，CPU 1.5 s，WS 140 MB）、`rustc` pid 3028（StartTime `00:38:45`，CPU 1.4 s，WS 67 MB）⇒ 同一 target 正被他人占用（不是我起的；我全程未执行任何 cargo/rustc）。**这正是 Leader 条件①的「不许并发」情形**：窗口此刻**不满足**，我继续保持不动。窗口内取证纪律也照旧——**未对 `target` 下任何产物取指纹**（只看进程表，不碰产物）。

---

## 14. 施工前自检：**带 dump 的 `runner.rs` 副本已生成并逐项校验**（仍未进树、仍未构建）

目的：窗口一开只需「覆盖 + 构建」，把编辑风险提前到无构建时段消掉。

| 项 | 结果 |
|---|---|
| 生成脚本 | `.tmp\k13\s3\make_patched_copy.ps1`（纯 ASCII，`NONASCII_COUNT=0`；只读 `runner.rs`、只写 `.tmp`，**从不写回源码**） |
| 原文件 | `92,170 B / 2,258 LF / 0 CR / sha256 22C529FBBDF8B614EAE429E97196881DB5C4BE32035406890EAB07F213119C6A` |
| 副本 | `.tmp\k13\s3\runner_patched.rs` — **93,650 B / 2,288 LF / 0 CR / sha256 `503C8A8E7AFBED4E9650F73C7985B7EF912E5620FC05CEB50CFAAA6661C18694`**，`NONASCII=0`；Δ **+1,480 B / +30 行** |
| 锚点唯一性 | `ANCHOR1_OCC=1`、`ANCHOR2_OCC=1`（不唯一即 `throw` 拒生成） |
| 只增不改 | `ROUNDTRIP_EQUAL_TO_SRC=True`（把两块原样删掉后与原文**逐字节相等**，`-ceq`） |
| 粘连检查 | `GLUE_BAD=0`（若块被拼到上一行行尾即 `throw`；此检查是坑 53 的产物） |
| 源码未变 | `DST_SRC_UNCHANGED_SHA=22C529FB…`（生成前后同一值） |
| 插入点（副本行号） | **D1** `L640–L659`：紧跟 `L639 let function_registry = …`，在 `L660 let nested_runtime` 之前；**D2** `L674–L683`：在 `L673 .is_some();` 之后、`L684 if !local_function {` 之前 |
| 打印体 | 一律 `eprintln!`（stderr），stdout 字节不受影响（§8 闸门依赖此点） |

D1 终稿要点（相对 §1 的三处改动，都是**降编译风险**，不改语义）：① 用 `function_registry.functions.keys().copied()` 收 id 再 `sort_by_key(|k13_id| k13_id.0)`，避开 `(&id, &func)` 元组模式匹配的借用细节；② 取值走公开方法 `get(k13_id)`；③ 排序后打印（`HashMap` 序不稳，排序后 dump 才可逐行 diff）。

**窗口内的实际动作**因此简化为：把 `runner_patched.rs` 覆盖到 `third_party\runmat\runmat-vm\src\interpreter\runner.rs`（改后三元组 = 上表副本值，可直接核对）→ `-j 1` detached 构建 → 拷出 exe → 跑 `-Tag dump -Dump` → 跑完用 `runner.rs.before` 覆盖回退（sha 必须回到 `22C529FB…`）→ 重建一次。

**仍未施工、仍未构建**：`runner.rs` 现值为 `22C529FB…`（与本表原文件一致），本轮未执行任何 `cargo`/`rustc`。

---

## 15. 判数自动化：`compare_dump.ps1`（把原始 dump 直接折成 §12.3 的四问答案）

窗口内最耗时的是「人读 stderr 再手算」，故把它做成脚本：`.tmp\k13\s3\compare_dump.ps1`（**6,371 B / `BEEFFF32D47E74EED9EB521B3CB37CF883AB98D4889A3D7EC5A11DC7D6E8B176` / 非 ASCII=0**）。输入=`out_dump\<cell>.stderr.bin` + `calibration_dump.tsv` + `predicted_fns.tsv`；输出 `compare_dump.tsv` 一张表 + Q1/Q3 摘要。

**每格输出列**：`exit / outB / shaMatch / units / tableRows / maxTable / callRows / callUnit / callId / callLocal / callCallee / fnAOrd / idEqOrd / calleeInToolbox`

**自动回答的四问**（对应 §12.3）：
- **Q1** `idEqOrd`：`callId` 是否等于 `fnA` 的声明序号（`predicted_fns.tsv`）；`NO` 即说明合并单元排序口径与假设不同，**先修口径再下判**。
- **Q2** `callLocal`：`true`/`false`，直接喂 §5 判据 1/2。
- **Q3** 按症状（`outB`）分组，列出该症状下**去重后的 `id/callee/local` 集合**；若同一症状出现多个不同 `callee`，说明一次运行内有多次绑定，须按 §12.3 第 3 问回查。
- **Q4** `calleeInToolbox`：`callee` 是否落在 `toolbox\optim_batch\*.m` 的函数名集合里（脚本运行时枚举该目录，本次实测 `TOOLBOX_OPTIM_BATCH_FUNCS=8`）。

### 15.1 合成样例自测（**已通过**，`.tmp\k13\s3\out_selftest\`）

用手造 dump 文本覆盖四种症状 + 序号偏移，实跑结果（`compare_selftest.tsv`，320 B / `3D1B8E0E…`）：

| cell | outB | units | maxTable | callId | callLocal | callCallee | fnAOrd | idEqOrd | calleeInToolbox |
|---|---|---|---|---|---|---|---|---|---|
| min | 84 | 2 | 2 | 0 | true | pad01 | 0 | YES | NO |
| k3 | 94 | 2 | 2 | 0 | true | fnA | 0 | YES | NO |
| k4 | 181 | 2 | 1 | 0 | true | simulannealbnd | 0 | YES | **YES** |
| ord4z | 76 | 2 | 3 | 2 | true | pad01 | 2 | YES | NO |

要点校验：`units=2`（两个单元各打印一次表）、`maxTable` 取各单元最大值、`ord4z` 的 `id=2` 与 `fnAOrd=2` 对上、`calleeInToolbox` 只在 `simulannealbnd` 一格为 `YES`（证明 Q4 的名字集合真的生效而不是恒 YES/恒 NO）。**注意**：样例里 `min(84B)` 与 `k3(94B)` 同为 `id=0/local=true` 而 `callee` 不同——这正是真 dump 必须给出的判别信号；样例是**造的**，只证明脚本能算对，不证明任何 K13 结论。

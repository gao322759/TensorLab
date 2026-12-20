# `TL-L2-FILENAME-FUNC-VISIBILITY` —— Patch Plan（**计划，不含代码，未构建**）

- 作者：numeric-core-lead；时间：2026-12-09 04:0x（文件 mtime 为准）
- 状态：**待 Leader 裁决后放行**。本文只写方案与取证清单，**未改任何树内文件、未建 worktree、未构建**。
- 证据底座：`k13-matlab-truth-matrix.md`（同目录，双侧实测矩阵）。本文所有结论都引用它，不重复贴原始输出。

---

## 0. 一句话方案

本单**不是一个缺陷，是两个方向相反的缺陷**，必须一起改才能对齐 MATLAB：

| 编号 | 方向 | 现象 | 目标位置 |
|---|---|---|---|
| **B1（过宽）** | 声明名泄漏成外部可见名 | `fnB(3)`/`fnA(3)`→503、`fnR2(3)`→803、`fnS2(3)`→804；MATLAB 全为 `UndefinedFunction` | `runmat-vm\src\bytecode\program.rs:145` 的键来源 + `runmat-core\src\session\compile.rs:1199/1210` 的持久化过滤 |
| **B2（过严）** | 文件入口按名字硬校验 | `zb_dup(3)`/`zzw(3)`→`RunMat:FunctionNameMismatch`；MATLAB 分别给 503/803 | `runmat-core\src\session\run.rs:264-275` |

> 只改 B1：`zb_dup(3)` 仍然报错（B2 未修），Leader 的「`zb_dup(3)` 必须能拿到 503」不可能达成。
> 只改 B2：`fnB(3)`、`fnS2(3)` 仍然可调，仍偏离 MATLAB。⇒ 两条必须同批。

## 1. 判据伪码（据 MATLAB 双侧实测，非推断）

```
// 外部可调用名 = 只有「文件名」这一个门；「首函数」不是可见性来源，只是按文件名调用时被执行的那一个。
fn visible_externally(decl: FunctionDecl, file_stem: &str) -> bool {
    matches!(decl.name.as_str(), n if n == file_stem)      // 仅当声明名恰好等于文件名
}

// 按文件名调用（MATLAB 语义，用于 B2）：
fn resolve_entry(registry_this_file, requested_name) -> Option<FunctionId> {
    registry_this_file.resolve_name(requested_name)               // 1) 同名声明（正常 .m）
        .or_else(|| registry_this_file.resolve_name(leaf(requested_name)))
        .or_else(|| entry_function_of_file(registry_this_file))   // 2) 回落：文件首函数（MATLAB 允许）
}

fn entry_function_of_file(registry) -> Option<FunctionId> {
    // 该文件自身 registry 中 FunctionId 最小的那个函数（FunctionRegistry::new 按 id 升序装载，见
    // program.rs:141-148；source_functions[source_id] 的 Vec 亦为升序 ⇒ 首元素即首函数）
    registry.functions.keys().min()   // ← 需在窗口内做 1 次断言验证「最小 id == 首声明函数」
}
```

**与 Leader 03:58 附条件①的差异（已裁定：按实测）**：Leader 03:58 要求判据为「首函数 **且** 文件名==函数名」；
实测（`k13-matlab-truth-matrix.md` §2.2 / §9）证明 MATLAB 里**首函数的声明名同样不可见**（`fnR2(3)`→`UndefinedFunction`），
所以正确门只有「名字==文件名」，**不含**「首函数」这个并列条件；「首函数」只出现在 B2 的入口回落里。
**Leader 04:10 已裁：判据按实测，「首函数」并列项撤回。** 其补充机制（按本文记录）：
MATLAB 把**文件名本身视作一个隐形函数声明**，因此文件内再声明同名函数必然冲突
（`foo.m` 里声明 `foo` ⇒ `MATLAB:mir_error_duplicate_function_name`）——这解释了「文件名」为何是身份而非入口标签。

## 2. B2 实施点（过严 → 对齐）

- 文件：`third_party\runmat\runmat-core\src\session\run.rs`
- 插入点：`:264-275`，现有代码是关键：`resolve_name(&name).or_else(|| resolve_name(leaf_name)).ok_or_else(|| FunctionNameMismatch)`
- 改动：在 `or_else(leaf_name)` 之后、`ok_or_else` 之前插入 `or_else(|| entry_function_of_file(&registry))`；
  `ok_or_else` 与 identifier `:273` 保持不变（**保留错误类型**，只在前面多一条回落）。
- 语义影响面：`zb_dup.m`/`zzq.m`/`zzw.m` 这类「文件名 ≠ 首函数名」的 `.m`，从「拒绝执行」变为「按文件名执行首函数」——
  与 MATLAB 一致；同时这是**放宽**，对现存用户代码只会让原本报错的调用开始工作（无回归风险方向）。
- 不需要动 `runmat-config\src\project\source_index.rs`（①的文件名索引本来就是对的，`which`/`exist` 已按文件名命中，实测 `exist('zb_dup')`=2 双侧一致）。

## 3. B1 实施点（过宽 → 收敛）

**关键有利事实**：TL 里已经有一条现成通道——`private_companion_function_names`
（`compile.rs:1109` 参数 → `:1160`、`:1199`、`:1210` 三处过滤），命中者**不进 `session_registry`**，
但仍留在 `execution_registry`（`:1200` 无条件 `insert_replacing_name`；`:1215` `bytecode.function_registry = execution_registry`）。
这正是我们要的语义：**本次执行内 local→local 仍然能解析，下一次外部调用看不到**。

- 现状来源：该集合只从 `companion.private_function_names` 取（`compile.rs:934-935`），而它只在
  `is_private = private_owner_scope.is_some()`（`compile.rs:338`）时被填充，即只覆盖 MATLAB `private\` 目录与 package-private。
  **loose 兄弟文件的普通函数完全不在其中** ⇒ B1 的根因。
- 改动 A（采集）：在 loose 合成处 `compile.rs:658 compose_loose_project_async`（并入循环 `:672-721`、`:711 out.extend_body`）
  记录每个 sibling 文件的「非首函数」声明名，收进一个新集合（如 `loose_companion_hidden_names`）。
- 改动 B（消费）：把该集合与 `private_companion_function_names` 取并集后传入 `:1109` 的那个参数
  （即 `:1160`/`:1199`/`:1210` 的过滤条件不变，只扩大集合）。
- **顺序敏感**：`FunctionRegistry::new` 用 `or_insert`（`program.rs:145`）+ 按 id 升序装载（`:141-142`）
  ⇒ 同名取**最小 id**。「首函数/非首函数」的判定必须建立在「同一 source_id 内 id 升序 = 声明顺序」这一前提上，
  窗口内必须先断言这一点（一次小测试即可），否则会把首函数误判为非首。

### 3.1 为什么不是「删键不删 id」

Leader 的备选方案（同 id 则只删键）在本单**不适用**：`names` 里根本没有 `zb_dup` 键
（`k13-matlab-truth-matrix.md` §5.2：全树 4 个写点全部以 `display_name`/qualified 别名成键，无 stem 键）。
本单要删/过滤的是**声明名键**（`fnB`/`fnA`/`fnR2`/`fnS2`），它们的 id 是各自函数体，不能删 id（本次执行内还要 run）。

## 4. `.before` 四元组清单（窗口开启后第 1 步就采，改前）

对每个将改动的文件，按固定口径采 `bytes | sha256 | mtime | 行数(口径B)`，并落
`.tmp\k13\vendor-before\<文件名>.before`：

| # | 文件 | 预计改动 |
|---|---|---|
| 1 | `third_party\runmat\runmat-core\src\session\run.rs` | B2 插入 1 处 `or_else` |
| 2 | `third_party\runmat\runmat-core\src\session\compile.rs` | B1 采集集合 + 传参并集 |
| 3 | `third_party\runmat\runmat-vm\src\bytecode\program.rs` | **预计 0 改动**（若需要暴露「按 source 取首函数」的只读访问器则 +1 个 pub fn，不算行为改动） |
| 4 | `target\artifacts\tensorlab-*.exe`（新构建产物） | 新 exe 三元组 + 与基线 `C6BAF980…` 的差异说明 |

补充要求（沿用既有约定）：
- 树内编辑必须原子：`*.new` → 自检 → `Move-Item -Force`；**禁止 `File::Copy` 直接覆盖**。
- vendor 改动属 patch：改后 `.before` 与新态两套四元组都要留，且**不自我引用**新文件自身 sha。
- 构建前 `TEMP`/`TMP` 显式指向 F: 并打印实际值；日志落 F:；绝不删 C: 内容。
- 基线 exe（改前证据）= `tensorlab-v2final-C6BAF980-20261208-220605.exe`（180,750,848 B，mtime 22:06:05.311）。
  **`B3569631…fmt3` 是 FORMAT 单的验收基座，不是本单基座。**

## 5. 验收矩阵（改后必须逐格实测，双侧）

| # | 表达式 | MATLAB 真值（已实测） | 改后 TL 期望 | 当前 TL 基线（实测） |
|---|---|---|---|---|
| V1 | `zb_dup(3)`（`zb_dup.m`=首函数`fnB`+local`fnA`） | 503 | **503** | `RunMat:FunctionNameMismatch` |
| V2 | `fnB(3)` | `UndefinedFunction` | **未定义函数类别**（不要求逐字） | 503 |
| V3 | `fnA(3)` | `UndefinedFunction` | **未定义函数类别** | 503 |
| V4 | `zzw(3)`（`zzw.m`=首函数`fnR2`+local`fnS2`） | 803 | **803** | `FunctionNameMismatch` |
| V5 | `fnR2(3)` | `UndefinedFunction` | **未定义函数类别** | 803 |
| V6 | `fnS2(3)` | `UndefinedFunction` | **未定义函数类别** | 804 |
| V7 | 正常 `.m`（文件名==首函数名）调用 | 值 | **不变**（回归格） | 值 |
| V8 | package/class/`private\` 可见性 | （既有行为） | **不变**（回归格） | 不变 |
| V9 | `which('zb_dup')`/`exist('zb_dup')` | 路径 / 2 | **不变** | 路径 / 2 |
| V10 | 同文件内 local→local 调用（`fnB` 内部调 `fnA`） | 正常 | **不变**（B1 只过滤持久化，不动 execution_registry） | 正常 |
| V11 | **污染布局** `g5i`：`zb_dup.m` + `other.m`（声明 `function y = zb_dup(x); y = x+900`）下 `zb_dup(3)` | **503** | **503**（修前 TL=**903**，静默错绑，见 matrix §10） | 903 |

- **V11 是「B1 掩盖 B2」的判决格**（Leader 04:21 升级为**比干净布局更硬**的判决格）：
  污染布局下 MATLAB 仍给 503；修前 TL 给 903（执行了 `other.m` 同名声明的函数）。**修后必须回到 503**；
  **若修后在该格变成 `FunctionNameMismatch`，同样判失败**——B2 的要求是「让文件名调用走通」，不是「把错绑换成报错」。
- **V12（高危清单格，Leader 04:21 指定）**：`g5i` 下须给 `which('zb_dup')`、`exist('zb_dup')`、**实际执行体**三者的原文，
  并作为「静默错绑」单独进最终报告高危清单（不是 B1/B2 的附注）。
- 修后需给出**两张**六入口表：干净布局（`g5e`/`g5h`）与污染布局（`g5i`），不是一张。

- **V2/V3/V5/V6 判据口径**：只要求**错误类别**是「未定义函数」（`RunMat:UndefinedFunction` 一类），
  不要求逐字匹配 MATLAB 文案（Leader 已明确）。
- **V1/V4 是本单唯一正向证据**：由「报错」变「取值」。⚠️ 这与 Leader 03:58「`zb_dup(3)==503` 原样保持」表述不同——
  基线并不保持 503，见 `k13-matlab-truth-matrix.md` §3。
- 每格留 raw stdout/stderr + 三元组 + 命令原文；TL 侧退出码用 `.ExitCode` 采，不写 `%ERRORLEVEL%`。

## 6. 风险与前置

| 风险 | 说明 | 处置 |
|---|---|---|
| R1 名称收敛误伤内部解析 | 若某些路径靠全局 `names` 做同文件内解析，会把 local→local 打断 | V10 必须实测；B1 走 execution_registry 保留通道正是为规避它 |
| R2 「最小 id == 首声明函数」未证 | `FunctionRegistry::new` 只保证按 id 升序装载，不保证 id 顺序 == 源码声明顺序 | 窗口内先做 1 次断言，再写 B1 |
| R3 破坏面 0 ≠ 影响面 0 | 对外部用户代码：原本能调 `fnB` 的代码将开始报未定义（**行为收窄**） | 作**兼容性变更登记**（gaps + CHANGELOG 口径），由 platform 落笔 |
| R4 9 个探针布局 | `docs\review` 内 9 个「文件名≠首函数名」探针中，`k13_probe_calls_user_fn` 依赖「能按声明名调到同目录别的文件的函数」，收敛后会失效 | 按已批处置：拆脚本+独立 `k13_probe_inner.m`；`pa_fnA/pa_fnB`→改文件名；`mlv_driver`+`mlv2..4` 留 1 改名余作废；`cell_myprobe`/`zaw2` 作废；**每处前置断言 `which('<name>')` 命中** |
| R5 探针脚本引用 | `.ps1` 按路径 run，无按名引用；但 `.tmp` 内临时脚本**未扫** | 报告写「扫了 `docs\review` 全部 `.ps1`（仅 1 处注释命中）；`.tmp` 未扫，理由是临时脚本不入交付」——不默认为零 |
| R6 窗口占用 | 需向 Leader 申请，且窗口内串行 `FILENAME → SIND → ELFUN-INV → LASTWARN-NARGIN` | 认领前报「本次窗口占用哪张单」 |

## 7. 明确不做

- 不修 `foo.m`（次函数与文件名同名）在 TL 被接受这件事——MATLAB 判为解析错误，属**解析宽松**差异，另立登记，不在本单。
- 不动 `apply_function_precedence` 的同名去重策略（G1 的 (i) 层），除非 V 格实测显示它参与 V1–V6。
- 不动 `source_index.rs`、`which.rs`、`path_search.rs`（实测双侧一致）。
- 不改 L0 载荷契约、不动 `tl-kernel` 门面。

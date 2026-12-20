# 裁决记录：函数可见性「不做·保持现状」

- 单据：`TL-L2-VISIBILITY-RULING-RECORD`（承接已 cancelled 的 `TL-L2-FILENAME-FUNC-VISIBILITY`）
- 记录时点：2026-12-10 18:58（本文件不做任何实现、不改任何产物代码）
- 性质：**裁决落地与证据封存**。本文件**不关闭**本单已证的任何缺陷，只关闭「用 P1/P2 停发布来修」这一条**修法**。

> **R8 声明**：本文件**不改写 B1 原结论**。B1 原文在 `runmat-core\src\session\compile.rs:717-736`（文件的唯一可调身份是文件名词干；除「首个声明且 leaf==stem」外都记入 `loose_hidden_names`）**原样保留**。本文件只增加记录，不删、不订正原句；若要纠错，按「保留原句 + 紧跟订正行 + 说明上一轮为何错漏」的格式追加。

---

## 1. 裁决原文与时点

- **原文**：「函数可见性：不做，保持现状」
- **时点**：2026-12-10 18:52
- **渠道**：web
- **来源**：用户本人（经 team-leader 于 18:55:46 转达；同一决定在看板上表现为 `TL-L2-FILENAME-FUNC-VISIBILITY` 于 18:55 被标为 cancelled）
- **执行口径**：函数可见性（`feval`/句柄拿不到 `private\` 与 local 函数）**保持现状，不做修改**；本条不改源码、不构建。

## 2. 实际做过的取证（分母给全）

完整逐文件三元组见 `EVIDENCE-MANIFEST-20261210.txt`（**10,678 B / LF 79 / CR 0 / `A77211926E71450B3AF5A5EB1DE6B1AE0617D733E04CAF0F170ABB373AF00D68`**，收录 79 个文件，含全部 raw 与 fixture）。以下 sha 均为本文件写作时**现采**，未照抄历史消息。

### 2.1 文档与基线

| 件 | bytes / LF / CR | sha256 |
|---|---|---|
| `FIX-MATRIX-P1P2.md`（33 格四列矩阵：△推导 8 / ※未定 6 / —不受影响 19） | 12,313 / 136 / 0 | `E5742A588FD548558E5C618D00BB98822DBE9B4B5C952B1607625042940636A7` |
| `FIX-ORDER.md`（§0–§15 + 07:31 修正段） | 41,303 / 473 / 0 | `215FEFEF67E7B9E470546854A8D5DEB68AB28FD8123E6A5518CD3A59EE1D4887` |
| `BASELINE.md`（`a=103` / `g5=503` 钉死） | 8,261 / 152 / 0 | `3A91A5CDEC48C3A32AD10F21B1DF4B4878A465541BA6A742A04703373E38F0BA` |
| `BASELINE-C4-RETEST.md`（C4 重验 6/6 = 108–113） | 3,399 / 73 / 0 | `B717C22F63B8E8FFC7F7A80251FE08610C68629D03752E494A96FD06F06C195E` |

`WHITELIST-*`：本目录与全项目扫描**未发现** `WHITELIST-*` 文件（扫描结果已写入 manifest 头部），故无「删/未删」问题；若日后出现，按硬约束不得删。

### 2.2 实跑证据（raw 全部在盘，逐格三元组见 manifest）

| 实验 | 格数 | raw 前缀（`.tmp\k13\fname-feval-20261210-0705\out\`） |
|---|---|---|
| feval 12 格（`a_only`/`b_local`/`g5` × 直接 / feval / 别名 / 别名 feval） | 12 | `F_*.stdout.bin` + `F_*.matlab.out.bin` |
| private 布局 6 格（`outer` / `outer_lit` / `outer_var` / 顶层 `helper` 的直调与两种 feval） | 6 | `H_priv.stdout.bin` + `H_priv.matlab.out.bin` |
| 句柄 3 布局（`@fnA` / `@zb_dup` 创建与调用） | 12 | `K_*.stdout.bin` + `K_*.matlab.out.bin` |
| 两文件 `stem_test`（`za`/`zb` 交叉绑定） | 5 | `S_stem.stdout.bin` + `S_stem.matlab.out.bin` |
| 三文件 `stem3_test`（`za`/`zb`/`zc` = 500/300/100，4 次独立进程） | 5×4 | `T_stem3.stdout.bin` |
| 改前控制 `wprobe`（WP1 直调 / WP2 feval / WP3 句柄，均在本文件内调 local） | 3 | `.tmp\k13\fname-fix-20261210\out\WP{1,2,3}.stdout.bin` + `.matlab.out.bin` |

运行纪律：每格独立进程、一次只跑一个目录；TL 侧全部用冻结副本 `exe-frozen\tensorlab-BB986306.exe`（180,847,104 B / `BB986306A5732A154D307AFDEE85AD4931A30773B3AAD7C7F3CA8D8330CD79DE`，每次运行前后各核一次 sha）；MATLAB 侧一律 `bin\win64\MATLAB.exe -batch`，真值自取，不复用他人脚本。

### 2.3 源码侧只读取证（未改一行）

- 发布端：`runmat-core\src\session\compile.rs:1245-1267`（执行表无守卫、session 表有守卫）、`:960-963`（`private_companion_function_names` = `private_function_names ∪ loose_hidden_names`）、`:234-238`（`primary_visible` 时 display_name 取裸 leaf）。
- 名查找参与点：`:1269` → `:1271 bind_semantic_function_references`（定义 `:1452`）→ `:1457-1461` 用 `registry.resolve_name` 绑 `CreateFunctionHandle`；`:1497-1556` 用同一张表绑 `feval` 字面量。
- 解析两档：`runmat-vm\src\bytecode\program.rs:162-176`。

## 3. 不做的依据

1. **用户裁决**（§1）。跨层取舍（owner 域 vs 不做）不属 L2 单方面可定范围。
2. **算术支配**（推导项，非预测）：按「停发布守卫」实施 P1/P2 后，**确定的账是 修 4 / 破 4 / 净 0**，且这 4 个「破」是**从与 MATLAB 一致变成报错**（矩阵 29、30、32、33 四格）。最好情况（假设 A 成立）也只到「修 8 / 破 6、净 +2」。
3. **不是「技术上不可行」**：可行，`resolve_name_in_private_scope`（`program.rs:166-176`）与 `private_owner_scope` 槽都在。是**取舍**——代价已算清，选择不做。

## 4. 现状的确定性描述（可核事实，非评价）

### 4.1 现在**对**的（不做才保得住）

| 格 | TL 实测 | MATLAB R2026a | raw |
|---|---|---|---|
| WP1 本文件内直调 local `w_direct` | **703** | **703** | `WP1.stdout.bin` / `WP1.matlab.out.bin` |
| WP2 本文件内 `feval('w_direct',3)` | **703** | **703** | `WP2.stdout.bin` / `WP2.matlab.out.bin` |
| WP3 本文件内 `h=@w_direct; h(3)` | **703** | **703** | `WP3.stdout.bin` / `WP3.matlab.out.bin` |

**这三格会被任何「修可见性」的改动动到**（改后按推导为 `UndefinedFunction`），所以「不做」是保住这三格的**唯一**原因。此句留档，避免日后误判为「漏做」。

### 4.2 现在**错**的（已证 3 条，逐条给实测；今后必须仍可被引用）

| # | 缺陷 | TL 实测 | MATLAB R2026a | raw |
|---|---|---|---|---|
| 1 | `b_local` 的 `@fnA`（句柄跨文件拿到兄弟文件的 local） | **503** | `MATLAB:UndefinedFunction` | `K_b_local.stdout.bin` / `K_b_local.matlab.out.bin` |
| 2 | `stem_test` 中 `za.m` 声明的 `fnA(3)`（外部按名调用，落到别的体） | **303** | `MATLAB:UndefinedFunction` | `S_stem.stdout.bin` / `S_stem.matlab.out.bin` |
| 3 | `priv_test` 的 `outer_lit(3)` / `outer_var(3)`（外部直调 local） | **703 / 703** | `MATLAB:UndefinedFunction` | `H_priv.stdout.bin` / `H_priv.matlab.out.bin` |

**这三条缺陷不因本单关闭而消失**，也**不因本裁决而变成正确**。

另有一条同源但已知且明确保留的现状：`g5` 的 `fnA(3)` TL=**503**、MATLAB=**103**；`zb_dup(3)` TL=**103**、MATLAB=**503**（词干跨绑，已另立缺口）。

### 4.3 落在「未定」的（※ 6 格，如实标未定）

矩阵 5、9、26、27、28、31 六格：全部是**直接调用**形态，其改后行为取决于「直接调用的绑定时点」，**该决定点未查到**。⇒ **未定**。

本文不含任何「修复完成」类表述（全文仅此一次提及该词以声明其不存在）：本单没有实施任何修改，`compile.rs` 至今 `27DA4203…074D`（71,532 B，mtime 2026-12-09 07:02:16）未被触碰。

## 5. 与其它单的边界

本裁决**不影响** `TL-K13-D-UNIT-ID`（函数绑定改为单元 id 相等）与 `TL-K13-G1`/`G4` 的成立性。

理由一句话：K13 治的是**绑定身份**——句柄跨编译单元按局部槽位寻址、且名字不校验导致的**静默错绑**；本单治的是**名字该不该发布进全局名表**。两者是独立机制：即使名字表完全正确，槽位寻址仍会把句柄指向另一个单元的体（K13 已由 8 格组合表实测钉死，B 不采纳、D 为唯一路线）。⇒ 「不做可见性」不为 D 增阻，也不为 D 减负；D 的必需性不依赖本裁决。

---
证据清单：`docs\review\2026-12-09-l2-filename-func-visibility\EVIDENCE-MANIFEST-20261210.txt`
本文件路径：`docs\review\2026-12-09-l2-filename-func-visibility\RULING-NOT-DO.md`

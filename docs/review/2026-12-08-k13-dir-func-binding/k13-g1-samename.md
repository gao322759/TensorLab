# G1：同名不同体（same-name different-body）能否被 B 关闭 —— 实测结论

任务单：`TL-K13-G1-SAMENAME-DIFFBODY`
日期：2026-12-09 03:0x–03:2x（+08:00）
背景设计稿：`k13-fix-design-b-d.md` §4（B/G1–G4）

---

## 0. 结论先行（三句）

1. **G1 已实测复现，不是推断**：句柄在单元 A 创建、在单元 B 调用，两个单元各有一个同名 `fnA`、函数体不同 ⇒ 实际执行了 B 的 `fnA`，返回 `203`，而正确值 `103`；`EXIT=0`、stderr 只有 `[VM nn.n ms]`，**没有任何诊断**。
2. **B 不能关闭 G1**：B 的拦截判据是「`function_name` 与目标槽位 `display_name` 是否一致」，本例两者**都是 `fnA`** ⇒ 名称校验通过；同时 `local=true`（目标槽位在调用方单元里确实存在）⇒ 严格拦截不触发。B 只覆盖「槽位落在**不同名**函数上」这一类。
3. **D 能关闭 G1 的条件是「单元身份相等」**，不是「函数体指纹」：创建单元 id 与执行单元 id 不等即拒/改道。所需信息见 §5。

---

## 1. 用例构造（全部为新增文件，未改动任何既有用例目录）

根目录：`F:\软件开发\TensorLab\.tmp\k13\g1\`

| 文件 | bytes | LF | CR | sha256 |
|---|---|---|---|---|
| `proj\za03_sa_named_vec.m`（入口，A 单元） | 473 | 21 | 0 | `79403279E3C9BD89C5FBF69B2ED72065C256E2999F18CEB8900E2D904627B44B` |
| `proj\fnA.m`（A 单元，体 = `x + 100`） | 37 | 3 | 0 | `8104CAC8C38DF2913A5CEC782ED9980A8B169F0C9EFB3DDACF83FD0ED903F90D` |
| `ctl\za01_ctl.m`（对照入口） | 41 | 2 | 0 | `5176ABB18D2F17F35B41C7695C636F84012F5E4EC280D291DA0DB893606B08B1` |
| `ctl\fnA.m`（= `proj\fnA.m` 的副本） | 37 | 3 | 0 | `8104CAC8C38DF2913A5CEC782ED9980A8B169F0C9EFB3DDACF83FD0ED903F90D` |
| `sub\solverX.m`（B 单元，**VM 直调**句柄 `h(v)`） | 41 | 3 | 0 | `C7DEA60B35E32BB339012E2854878B38BBBBB1EC8F1C32361FA3D4422A8C0EBD` |
| `sub\solverY.m`（B 单元，**`feval`** 路径） | 48 | 3 | 0 | `925C50547D428047E58CE37412BDF602D99F350C254CA5940BD85937027878E1` |
| `sub\solverZ.m`（B 单元，**`cellfun`** 路径 = handle→`Callable::Closure`） | 62 | 4 | 0 | `41492A5DD0BE30C32412AE56A922EC94AA78687C76F2A6347E02BFAE3ED0F95E` |
| `sub\fnA.m`（B 单元，体 = `x + 200`） | 37 | 3 | 0 | `C64740251F0639B8CE5AA0C953B8359132755A5FB013DB4DCAC8F8999EC3E1D6` |
| `sub\aa_pad.m`（B 单元的槽位配平函数） | 34 | 3 | 0 | `6C1B0171C4585F9832D51AEF5A525A6B3CBEBA10DD3EBE1EFBE5DB17C336AC4A` |

行数口径：口径 B（数 `0x0A`）；`LF`/`CR` 为字节计数。

入口脚本（A 单元）原文：

```
fprintf('G1_START\n');
addpath('F:\软件开发\TensorLab\.tmp\k13\g1\sub');
try
  a = solverX(@fnA, 3);
  fprintf('G1_DIRECT %.17g\n', a);
catch err
  fprintf('G1_DIRECT_ID %s\n', err.identifier);
end
try
  b = solverY(@fnA, 3);
  fprintf('G1_FEVAL %.17g\n', b);
catch err
  fprintf('G1_FEVAL_ID %s\n', err.identifier);
end
try
  c = solverZ(@fnA, 3);
  fprintf('G1_CELLFUN %.17g\n', c);
catch err
  fprintf('G1_CELLFUN_ID %s\n', err.identifier);
end
fprintf('G1_END\n');
```

`sub\solverX.m` 原文（唯一动作就是把句柄按 id 调出去）：

```
function y = solverX(h, v)
y = h(v);
end
```

> 说明：`addpath` 使 `sub` 目录成为**独立编译单元**（见 §3 的 `unit=0` / `unit=1`），这是构造"两个单元"的手段；`.tmp\k13\` 下 13 个既有格子目录**没有**被读取或修改。

---

## 2. 修前运行（证据运行：冻结基线 exe，非诊断 exe）

```
EXE_PATH   = F:\软件开发\TensorLab\target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe
EXE_BYTES  = 180750848
EXE_SHA256 = C6BAF9809B468271FF43868B8CEC6C66D0B9D068C38F516868F33F310CCDDAAD
EXE_MTIME  = 2026-12-08 22:06:05.311
COMMAND    = <exe> run "F:\软件开发\TensorLab\.tmp\k13\g1\proj\za03_sa_named_vec.m"
EXIT       = 0
STDOUT     bytes=58 LF=5 CR=0 sha256=1B5DC2F3F18230262F158A7FCB49319CC42D57E3AB89290CADAAD3BEF78AFF66
STDERR     bytes=14 LF=1 CR=0 sha256=F0C5FCD1988DD2E8B795FE754CBCD640356DDE8CF2DFF603EC700B905E692F98
```

stdout 原文（`out_pre\stdout.txt`）：

```
G1_START
G1_DIRECT 203
G1_FEVAL 203
G1_CELLFUN 203
G1_END
```

stderr 原文（`out_pre\stderr.txt`）：`[VM 183.0 ms]`

**读法（三条路径逐条）**：

- `G1_DIRECT 203` —— B 单元的 `solverX` 里 `y = h(v)`（VM 直调句柄）⇒ 执行了 B 的 `fnA`（`x + 200`）。
- `G1_FEVAL 203` —— `feval(h, v)` 路径（`call\descriptor.rs:342` 把 `bound_function` 直送 `feval_semantic(..., CallableFallbackPolicy::None, ...)`）⇒ 同样错体。
- `G1_CELLFUN 203` —— `cellfun(h, {v})` 路径（`cellfun.rs:763` 把 `Value::BoundFunctionHandle` 转成 `Callable::Closure{bound_function: Some(function)}`，再按 id 直调）⇒ **G4 的转义点确认可复现**。

`@fnA` 是在 A 单元里写的，A 单元的 `fnA` 体是 `x + 100` ⇒ 语义正确值应为 `103`。三条路径全部得到 `203`，即全部执行了 B 单元的 `fnA`。**三条路径都没有诊断**：`EXIT=0`，stderr 除 VM 计时行外为空，三个 `catch` 分支一次都没进（没有 `G1_*_ID` 行）。

## 3. 机制判据（**dump 来源标注：本节全部数据来自诊断 exe，只能称「机制取证」**）

> **provenance（硬性标注）**
> - 验收/行为证据 = 冻结基线 exe `C6BAF9809B468271FF43868B8CEC6C66D0B9D068C38F516868F33F310CCDDAAD`（§2、§4、§11）。
> - 机制取证 = 诊断 exe `D0286B78EB3FF1E33A277DF22AFA59CD870A30748ED1705F6A84DAB15C27A91B`（本节）。该 exe **带 K13 dump 补丁**，只用于看单元/槽位表与 `CALL` 行；**不得**作基线、不得作验收产物、不得进 exe 台账。

```
EXE_PATH   = F:\软件开发\TensorLab\.tmp\k13\s3\dump\tensorlab-k13dump.exe
EXE_SHA256 = D0286B78EB3FF1E33A277DF22AFA59CD870A30748ED1705F6A84DAB15C27A91B   （带 K13 dump 补丁，按既有约定不可作为基准/证据）
ENV        = K13_DUMP=1
EXIT       = 0
STDOUT     bytes=58 LF=5 CR=0 sha256=1B5DC2F3F18230262F158A7FCB49319CC42D57E3AB89290CADAAD3BEF78AFF66   （与 §2 逐字节相同 ⇒ dump 只走 stderr，stdout 未受影响）
STDERR     bytes=1578 LF=35 CR=0 sha256=7459308D97F7D4BE28857BB3A97A6387E097A4B124DEA29675B78DEBE1923429
```

stderr 中的 dump 字面行（`out_dump\stderr.txt`，去 VM 行后全量 32 行，见下）：

```
K13DUMP TABLE unit=1 slot=2 func=fnA src=2
K13DUMP TABLE unit=0 slot=0 func=solverX src=0
K13DUMP TABLE unit=0 slot=1 func=aa_pad src=0
K13DUMP TABLE unit=0 slot=2 func=fnA src=0
K13DUMP TABLE unit=0 slot=3 func=solverY src=0
K13DUMP TABLE unit=0 slot=4 func=solverZ src=0
K13DUMP CALL unit=0 id=2 local=true callee=fnA
K13DUMP TABLE unit=0 slot=0 func=solverX src=0
K13DUMP TABLE unit=0 slot=1 func=aa_pad src=0
K13DUMP TABLE unit=0 slot=2 func=fnA src=0
K13DUMP TABLE unit=0 slot=3 func=solverY src=0
K13DUMP TABLE unit=0 slot=4 func=solverZ src=0
K13DUMP TABLE unit=0 slot=0 func=solverY src=0
K13DUMP TABLE unit=0 slot=1 func=aa_pad src=0
K13DUMP TABLE unit=0 slot=2 func=fnA src=0
K13DUMP TABLE unit=0 slot=3 func=solverX src=0
K13DUMP TABLE unit=0 slot=4 func=solverZ src=0
K13DUMP CALL unit=0 id=2 local=true callee=fnA
K13DUMP TABLE unit=0 slot=0 func=solverY src=0
K13DUMP TABLE unit=0 slot=1 func=aa_pad src=0
K13DUMP TABLE unit=0 slot=2 func=fnA src=0
K13DUMP TABLE unit=0 slot=3 func=solverX src=0
K13DUMP TABLE unit=0 slot=4 func=solverZ src=0
K13DUMP TABLE unit=0 slot=0 func=solverZ src=0
K13DUMP TABLE unit=0 slot=1 func=aa_pad src=0
K13DUMP TABLE unit=0 slot=2 func=fnA src=0
K13DUMP TABLE unit=0 slot=3 func=solverX src=0
K13DUMP TABLE unit=0 slot=4 func=solverY src=0
K13DUMP CALL unit=0 id=2 local=true callee=fnA
K13DUMP TABLE unit=0 slot=0 func=solverZ src=0
K13DUMP TABLE unit=0 slot=1 func=aa_pad src=0
K13DUMP TABLE unit=0 slot=2 func=fnA src=0
K13DUMP TABLE unit=0 slot=3 func=solverX src=0
K13DUMP TABLE unit=0 slot=4 func=solverY src=0
```

逐行读法（引用字面行，不写散文推断）：

- `TABLE unit=1 slot=2 func=fnA src=2` —— A 单元（入口 + `proj\fnA.m`）里 `fnA` 占 **slot 2**、`src=2`。句柄 `@fnA` 携带的就是 `function=2`。
- `TABLE unit=0 slot=2 func=fnA src=0` —— B 单元（`sub\`）里 **slot 2 也恰好是 `fnA`**（这是我用 `aa_pad.m` 配平的，目的是让"槽位号碰撞"与"同名"同时成立）。
- **三条 `CALL unit=0 id=2 local=true callee=fnA`** —— 与 §2 的三条 203 一一对应（第 1、2、3 条 CALL 分别来自 `solverX` / `solverY` / `solverZ` 的帧）。三条全部 `local=true`、`callee=fnA`。
  ⇒ **`local=true` 且 `callee == 创建者给出的名称`**。B 的两条判据（本地存在性、名称一致）**三条路径上同时通过**，静默错绑照旧发生。
- **副产物（新证据，必须记入报告）**：同一进程内 `unit=0` 的槽位序在多次编译中**不稳定**——出现 `slot=0 func=solverX`、`slot=0 func=solverY`、`slot=0 func=solverZ` 三种排列，而 `slot=2 func=fnA` 始终不变。这直接说明**槽位号是"每次编译的局部编号"，不是函数身份**；K13 的错绑正是"用局部编号跨单元寻址"的必然结果，不是某个函数恰好排错。此点无条件支持 D（单元 id + 单元内槽位）而不是任何"编号配平"式修复。

## 4. 对照运行（证明 203 是"错体"，103 才是"本体"）

同一 exe（`C6BAF980…`），`ctl\za01_ctl.m`（与 `ctl\fnA.m` 同单元）直接调用 `fnA(3)`：

```
CTL_EXIT = 0
CTL_Y 103
```

⇒ A 单元 `fnA` 的真实输出 = `103`。§2 的 `203` 因此可判定为**执行了另一个函数体**，不是数值误差、不是容差问题。

## 5. B 能不能解决 G1 —— 不能，原因是判据维度不够

| B 的拦截条件 | 本例实测 | 是否触发 |
|---|---|---|
| 目标槽位**不存在**（`local=false` / 名称无法解析） | `local=true` | 否 |
| 目标槽位 `display_name` 与句柄携带的 `function_name` **不一致** | 两侧都是 `fnA` | 否 |

B 的两条路都不触发 ⇒ **G1 原样存活**。

B 能做到的只有：把"句柄指向了**别的名字**的函数"这一类错绑拦下来（例如 13 格 `min` 里 `id=2` 落到 `intlinprog`）。**"同名不同体"必须在报告里单列成缺口，不得写成已解决。**

### 5.1 一条对既有结论的更正（必须写进报告）

我此前基于 13 格 dump 写过"`local` 恒为 `true` ⇒ 名称回退永远不会触发"。**本次实验新增了一个反例场景**：在 `addpath` 引入第二单元、且 B 单元函数表**没有**该 id 时，dump 打出的是

```
K13DUMP CALL unit=0 id=2 local=false callee=-
```

（该行来自未加 `aa_pad.m` 的布局，同一入口、同一 exe，见 §7 的首次运行记录）。

⇒ 正确表述应为：**`local` 的取值是"场景依赖"的，不是恒真**。在 toolbox 场景（13 格）它是恒 `true`；在"句柄跨单元、且目标 id 超出执行单元槽位范围"的场景它是 `false`（此时名称回退会触发，本例中回退恰好指向了正确的 A 单元 `fnA`，于是"错绑"被意外救回，得 `103`）。**"只把 `CallableFallbackPolicy` 设成 `None` 就能拦住"仍然是错的**——这一点两句话都要写进报告，不能只留半句。

## 6. D 需要什么（G1 并入 D 的信息清单）

1. **单元身份**：`FunctionId` 旁挂 `CompilationUnitId(u32)`（`k13-fix-design-b-d.md` §D）。判据从"名称相等"升级为"**创建单元 id == 执行单元 id** 且 槽位在该单元内有效"。
2. **不需要函数体指纹**：本例两侧函数体不同但结构相同（都是 `x + c`），指纹可在编译期算出，但对"同一函数被编译两次"的合法场景会假阳；单元 id 是构造上唯一能区分"这是哪个单元的 fnA"的量。
3. **不需要 `SourceId`**：本次 dump 直接给出反证——A 单元的 `fnA` 报 `src=2`，B 单元的 `fnA` 报 `src=0`，而 13 格 `unit=0`（toolbox 单元）里 8 个函数**全部** `src=0`。`SourceId` 会退化为常量，不能当单元标签（与既有结论一致）。
4. **持久化边界**：单元 id 由 session 单调分配、**不跨进程/会话稳定** ⇒ 任何跨进程的载荷（`Value::BoundFunctionHandle` 经 `value_codec` 序列化）不得把 unit id 当身份存下来，只能存名字并在新会话按名重绑；或显式拒绝旧载荷（N3）。

## 7. 未完成项（如实登记）

| 项 | 状态 | 原因 |
|---|---|---|
| 改后运行（应在 B 修好、得到修复后 exe 后跑，期望三条路径的 `203` 变成显式错误或 `103`） | **未做** | B 尚未实现；干净 exe 由 runtime 的 `fmt3` 产出中；构建窗口单线程 |
| G2 假阳性对照（匿名/合成 `function_name`）运行 | **未做** | 需 B 实现后才能对照；用例设计已在 `k13-fix-design-b-d.md` N2 |
| 首个布局（无 `aa_pad.m`）的运行记录 | 已做，但**仅控制台输出、未持久化文件** | 该次运行 `EXIT=0`、stdout 为 `G1_START / G1_Y 103 / G1_END`、dump 含 `CALL unit=0 id=2 local=false callee=-`；因 `aa_pad.m` 已加入，该布局不可原样重放（重放需临时移走 `aa_pad.m`，会改变用例四元组，故不作证据使用，仅作 §5.1 的观察记录） |
| 构造演进说明 | 记录在案 | 本文件 §1–§3 的四元组是**最终版**（入口含三条路径）。此前存在一版只含 `solverX` 单路径的入口（250 B / `46AFD560…`），已**被覆盖、作废，不引用其任何数字** |

## 8. 追踪单

**标题**：K13-G1 同名不同体静默错绑（B 阶段无法关闭）
**现象**：句柄在单元 A 创建、在单元 B 调用；两单元存在同名函数但函数体不同 ⇒ 执行 B 的同名函数，`EXIT=0`、无诊断。
**最小复现**：本文件 §1 的 7 个文件 + §2 命令。
**判据**：`G1_Y` 值（`103`=正确 / `203`=错绑）；`stderr` 是否有诊断行。
**修复归属**：D（单元 id 相等性）。B 只能降低"异名错绑"，不改变本单。
**回归测试建议**：`crates\tl-kernel\tests\k13_g1_same_name_diff_body.rs`（同名句柄跨单元调用 ⇒ 必须报错或返回创建者单元的函数体，二选一，由 D 的语义定）。

## 9. 结论

**BLOCKED —— 表述收紧为：「G1 在 D 的单元 id 相等性落地前不修」，不是「G1 无法修」。** 登记为缺口，按 fail-closed 引用（缺口存在期间，跨单元句柄调用一律不保证语义正确，不得据此判定"通过"）。
实测证据：三条路径 `G1_DIRECT / G1_FEVAL / G1_CELLFUN` 全为 `203`，对照 `103`，`local=true`、`callee=fnA`、`EXIT=0`、无诊断。

---

## 10. 更正（非当事人登记；**逐条推翻台账**）

> 登记人：numeric-core-lead（非当事人登记：以下三条更正的对象是 Leader 台账与我此前文档中的表述，由我在本文件里逐条留痕）。

### 更正 1：`local` **不恒为 true**

| | 内容 |
|---|---|
| **原表述** | 「`local=true` 恒成立（13/13 格）⇒ 名称兜底从未被触发 ⇒ 设置 `CallableFallbackPolicy::None` 也拦不住」——其中**前半句（恒成立/从未触发）**为错。 |
| **实测反例** | `.tmp\k13\g2\` 布局：A 单元 `fnA` 占 `slot=3`，B 单元只有 `slot=0/1`。dump 字面行：`K13DUMP CALL unit=0 id=3 local=false callee=-`（会话 03:2x，诊断 exe `D0286B78…`，见 §11）。G1 早期布局（未加 `aa_pad.m`）同样打出 `CALL unit=0 id=2 local=false callee=-`。 |
| **新表述** | `local` 的取值是**场景依赖**的：13 格 toolbox 场景恒 `true`；「句柄跨单元 + 目标 id 超出执行单元槽位范围」时为 `false`，此时名称兜底**会**触发。因此「只把 policy 设成 `None` 就能拦住」**仍然**是错的（因为 13 格那种 `local=true` 且同名/异名撞位的场景根本走不到 policy 分支），但理由必须换成「判据维度不够」，不能再说「兜底从不触发」。 |
| **推翻范围** | 推翻 Leader 台账中「`local=true` 恒成立(13/13) ⇒ 名字兜底从未被触发」一句。 |

### 更正 2：`unit` 内槽位序**每次编译不稳定**

| | 内容 |
|---|---|
| **原表述** | 「按声明文件顺序编号」的口径（此前已因 `idEqOrd=NO` 13/13 作废）；随之而生的隐含假设是「同一单元槽位序固定」。 |
| **实测反例** | §3 dump 正文：同一进程内 `unit=0` 出现三种槽位序——`slot=0 func=solverX`、`slot=0 func=solverY`、`slot=0 func=solverZ`，而 `slot=2 func=fnA` 全程不变。 |
| **新表述** | 槽位号是**每次编译的局部编号**，不是函数身份。⇒ 任何「按编号配平/按编号对齐」式修复都不可行；这是 D（单元 id + 单元内槽位）必要性的**直接证据**，比原先的间接论证更硬。 |
| **推翻范围** | 推翻「编号可跨编译对齐」的任何暗示（含我自己的 `predicted_fns.tsv` 口径）。 |

### 更正 3：`SourceId` 不能当单元标签（本次 dump 再证）

| | 内容 |
|---|---|
| **原表述** | 「`SourceId` 也许能兼任 compilation-unit 标签」。 |
| **实测反例** | A 单元 `fnA` = `src=2`，B 单元 `fnA` = `src=0`，匿名闭包 = `src=1`，13 格 `unit=0`（toolbox 单元）8 个函数**全部** `src=0` ⇒ `src` 会退化为常量。 |
| **新表述** | `SourceId` 是函数粒子度的，且可退化为 0；D 必须新引入 `CompilationUnitId(u32)`。 |
| **推翻范围** | 与既有结论同向，保留并强化。 |

---

## 11. G2 补测：零假阳测点（当前行为基线）

> Leader 指出：G1 场景下 B 的判据全部通过、**根本不触发**，因此只证明「B 不解决 G1」，**不证明「B 生效时不误拒合法调用」**。本节补上两个天然测点（`local=false` 布局 + 合成名闭包），记录**修前（当前）行为**作为 B 的零假阳验收基线。

### 11.1 用例：`.tmp\k13\g2\`

| 文件 | bytes | LF | CR | sha256 |
|---|---|---|---|---|
| `proj\za01_g2.m` | 388 | 17 | 0 | `9BB1CCDDE85126032A9617D0715C38C9CA7D7ECEB1427A226A67ABF426AD292D` |
| `proj\fnA.m`（体 `x+100`） | 37 | 3 | 0 | `8104CAC8C38DF2913A5CEC782ED9980A8B169F0C9EFB3DDACF83FD0ED903F90D` |
| `sub\solverP.m`（`y = h(v)`） | 41 | 3 | 0 | `F293016A3C7CDC97C6812910F604B16CB7FF8673440AEE4D4D4EFBED2081D3C8` |
| `sub\solverQ.m`（`y = feval(h, v)`） | 48 | 3 | 0 | `34742E1E8172F33C0B17A568DA52994EF808336FE353D68555FC89F3AFA61FE2` |

> 以上四行均为 `Tri` 实测（bytes / `0x0A` 计数 / `0x0D` 计数 / SHA256），无占位值。

入口脚本原文：

```
fprintf('G2_START\n');
addpath('F:\软件开发\TensorLab\.tmp\k13\g2\sub');
try
  a = solverP(@fnA, 3);
  fprintf('G2A_OK %.17g\n', a);
catch err
  fprintf('G2A_ERR %s\n', err.identifier);
end
h = @(x) x + 1000;
try
  b = solverQ(h, 3);
  fprintf('G2B_OK %.17g\n', b);
catch err
  fprintf('G2B_ERR %s\n', err.identifier);
  fprintf('G2B_MSG %s\n', err.message);
end
fprintf('G2_END\n');
```

### 11.2 修前运行（冻结基线 exe `C6BAF980…`）

```
EXE_SHA256 = C6BAF9809B468271FF43868B8CEC6C66D0B9D068C38F516868F33F310CCDDAAD
EXIT       = 0
STDOUT     bytes=39 LF=4 sha256=459FF635E93FD75EB70275BC1DC4E6E4FA7EC1FA6B883E952136CE522BA4A706
STDERR     bytes=14 sha256=5B3401CD234E274B13D7BF875A9EF345B64FA829643A7990C29AC3A81A7AD938
```

```
G2_START
G2A_OK 103
G2B_OK 1003
G2_END
```

两条**都是合法调用、都成功、都无诊断**：

- `G2A_OK 103` —— **命名函数句柄跨单元、目标 id 在执行单元内不存在** ⇒ 名称兜底 → 回到 A 单元 `fnA` 的正确体（`x+100`）。**B 不得拒这一类**。
- `G2B_OK 1003` —— **匿名闭包**跨单元经 `feval` 调用 ⇒ 正确得到 `x+1000`。**B 不得拒这一类**。

### 11.3 机制取证（诊断 exe，只作机制）

```
EXE_SHA256 = D0286B78EB3FF1E33A277DF22AFA59CD870A30748ED1705F6A84DAB15C27A91B   （带 dump 补丁，仅机制取证）
EXIT       = 0
STDOUT     bytes=39 LF=4 sha256=459FF635E93FD75EB70275BC1DC4E6E4FA7EC1FA6B883E952136CE522BA4A706   （与 §11.2 逐字节相同）
STDERR     bytes=678 sha256=1E86957797FDABBA053A4E5CD0E9AFD9D5F602C65D702D54707580135BF89F6F
```

dump 字面行（全部）：

```
K13DUMP TABLE unit=1 slot=3 func=fnA src=2
K13DUMP TABLE unit=1 slot=4 func=anonymous#2 src=1
K13DUMP TABLE unit=0 slot=0 func=solverP src=0
K13DUMP TABLE unit=0 slot=1 func=solverQ src=0
K13DUMP CALL unit=0 id=3 local=false callee=-
K13DUMP CALL unit=1 id=3 local=true callee=fnA
K13DUMP TABLE unit=2 slot=3 func=fnA src=2
K13DUMP TABLE unit=2 slot=4 func=anonymous#2 src=1
K13DUMP TABLE unit=0 slot=0 func=solverQ src=0
K13DUMP TABLE unit=0 slot=1 func=solverP src=0
K13DUMP CALL unit=0 id=4 local=false callee=-
K13DUMP CALL unit=1 id=4 local=true callee=anonymous#2
K13DUMP TABLE unit=1 slot=3 func=fnA src=2
K13DUMP TABLE unit=1 slot=4 func=anonymous#2 src=1
```

逐行读法（只引字面行）：

- `TABLE unit=1 slot=3 func=fnA src=2` / `TABLE unit=0 slot=0 func=solverP src=0` / `slot=1 func=solverQ` —— A 单元 3 个函数、B 单元 2 个函数 ⇒ **A 的 id=3 在 B 里不存在**。
- `CALL unit=0 id=3 local=false callee=-` —— `local=false`、`callee=-`：执行单元里查不到 id=3 ⇒ 名称兜底路径触发，随后 `CALL unit=1 id=3 local=true callee=fnA` 落到 A 单元 ⇒ `103`。**这就是 §10 更正 1 的反例场景。**
- `TABLE unit=1 slot=4 func=anonymous#2 src=1` —— **匿名闭包在注册表里有合成名 `anonymous#2`**、占 `slot=4`、`src=1`（命名函数是 `src=2`）。
- `CALL unit=0 id=4 local=false callee=-` → `CALL unit=1 id=4 local=true callee=anonymous#2` —— 匿名闭包同样走"id 不存在 ⇒ 名称兜底"两级，最终 `1003`。

**对 B 的硬含义（写进 B 验收）**：

1. 合成名格式是 `anonymous#<name>`，`n` 是**编译期计数器**；不同单元各自都有 `anonymous#1/anonymous#2` ⇒ 合成名**不唯一**。B 若用「name 必须等于目标 display_name」做严格拦截，在跨单元时必须放行"名称兜底"这条合法路径，否则即时产生假阳；而如果不拦，`anonymous#2` 落到别的单元的 `anonymous#2` 上又会变成 G1 类错绑。
2. `src=1`（匿名）与 `src=2`（命名）在**同一单元内**可区分，但跨单元无意义（13 格 toolbox 单元全 `src=0`）⇒ **不能用 `src` 替代单元 id**。
3. 因此 G2 的"零假阳"无法靠名称判据达成，只能靠 D 的"单元相等 + 单元内槽位"；B 若要落地，必须明示"名称比对只在 `local=true` 且两侧 name 均非合成名时才作为拒绝依据"，否则不许落地。

---

## 12. D 的前置清单（落地前必须报用户，载荷契约改动不代批）

1. `CompilationUnitId(u32)` 由 **session 单调分配**。
2. **不跨进程 / 不跨会话稳定**（持久化必须按名重绑，见 §6 第 4 条）。
3. 持久化策略：`Value::BoundFunctionHandle` 的载荷**不写 unit id**；旧载荷**显式拒绝**（`K13_LEGACY_ARTIFACT_REJECTED`），不得"能解就解"。
4. `FunctionId` 保持 `usize` 不动 ⇒ **不触** `CreateBoundFunctionHandle` 指令编码 / MIR / 缓存格式（这也是不选 A 的核心理由）。
5. `Value` 载荷**升版本 + CHANGELOG**；`xtask layers` 违规数 = 0；同时声明「`xtask layers` 只 walk `crates`/`apps` ⇒ 『无违规边』≠『无越层』」。`third_party\runmat` 的任何改动均属越层，按 vendor patch（P10）报批。

---

## 13. B 适用域组合表（Leader 要求；据此重裁 B 是否采纳）

### 13.0 新增变体实测：**同目录**同名不同体（G1 变体 1）

目录 `.tmp\k13\g1b\`，同一单元内两个文件都声明 `fnA`（体分别 `x+100` 与 `x+500`）：

| 文件 | bytes | LF | CR | sha256 |
|---|---|---|---|---|
| `za01_g1b.m` | 295 | 15 | 0 | `2A58A4379F255BC6942086945FDD94A1AEA34A94685EF2CB4DE0EF19101A654D` |
| `fnA.m`（体 `x+100`） | 37 | 3 | 0 | `8104CAC8C38DF2913A5CEC782ED9980A8B169F0C9EFB3DDACF83FD0ED903F90D` |
| `zb_dup.m`（声明名也叫 `fnA`，体 `x+500`） | 37 | 3 | 0 | `3F762C76FBFC4AC04517ACC2220BDA99E82F5C23522FE783CDF0E16CE025F3FF` |

修前运行（冻结 exe `C6BAF980…9DDAAD`）：

```
EXIT       = 0
STDOUT     bytes=47 LF=4 sha256=0B517E650FB5BA5A96867DBC7B28FD3916AA01CF5954171E5A0843290DAA562D
STDERR     bytes=15 sha256=D995D0F84E210348DF91E76182EDD61489F9B042C495E3D705D6B8659775AFDD
G1B_START / G1B_DIRECT 503 / G1B_FEVAL 503 / G1B_END
```

机制取证（诊断 exe `D0286B78…5C27A91B`，仅机制）：

```
K13DUMP TABLE unit=1 slot=2 func=fnA src=2
K13DUMP CALL unit=1 id=2 local=true callee=fnA
K13DUMP TABLE unit=2 slot=2 func=fnA src=2
K13DUMP CALL unit=1 id=2 local=true callee=fnA
```

读法（只引字面行）：单元表里**只有一个** `slot=2 func=fnA src=2` ⇒ 两条同名声明被合并为一条，**后声明者获胜**（`x+500` ⇒ `503`）；`local=true`、`callee=fnA`。**同单元、同名、同 id ⇒ 名称判据永远通过**，且没有任何诊断（`EXIT=0`）。

### 13.1 组合表（全格子）

判据枚举：`local` ∈ {true, false} × `name` ∈ {一致, 不一致} × `合成名` ∈ {是, 否}。证据列写实测来源；标「推定」的格子**没有**实跑数据，不得当结论引用。

| # | local | name | 合成名 | 实测/推定 | 证据（字面行或运行） | B 是否触发 | 触发是否可能误拒合法调用 | 能否拦住 G1 或其变体 |
|---|---|---|---|---|---|---|---|---|
| 1 | true | 一致 | 否 | **实测** | G1（`CALL unit=0 id=2 local=true callee=fnA`，`203`）；G1b（`CALL unit=1 id=2 local=true callee=fnA`，`503`） | **否**（两条判据全通过） | 不适用（不触发） | **不能**：G1、G1b 原样存活 |
| 2 | true | 一致 | 是 | **实测** | G2（`CALL unit=1 id=4 local=true callee=anonymous#2` → `1003`）：创建单元内自调匿名闭包 | 若实现"合成名不参与校验"= 否；若实现"合成名一律拒"= **是** | **是**（该调用完全合法） | 不能（同 #1 结构） |
| 3 | true | 不一致 | 否 | **实测** | 13 格 `min`：`CALL unit=0 id=2 local=true callee=intlinprog`，stdout 84 B（NotEnoughInputs） | **是** | 否（合法调用不会落到异名函数上） | **能**：拦住 13 格实测的异名错绑 |
| 4 | true | 不一致 | 是 | 推定（无实跑） | 无 | 是 | **是**（跨单元调匿名闭包时，两侧都是 `anonymous#<name>` 但 n 不同 ⇒ 名称必然不一致） | 能"拦住"，但同时假阳 |
| 5 | false | 一致 | 否 | **实测** | G2：`CALL unit=0 id=3 local=false callee=-` → `103`（名称兜底救回） | 若"`local=false` 一律拒" = **是**；若"放行名称兜底" = 否 | **是**（若一律拒：这条合法调用被误拒） | 不能（此格本就靠名称兜底正确） |
| 6 | false | 一致 | 是 | **实测** | G2：`CALL unit=0 id=4 local=false callee=-` → `1003` | 同上（取决于策略） | **是**（若拒/若按合成名降级） | 不能 |
| 7 | false | 不一致 | 否 | 推定（无实跑） | 无（`callee=-` 时无目标可比） | 无法判定（没有 target 可比） | 否（无法判定 ⇒ 只能放行或另报） | 不能 |
| 8 | false | 不一致 | 是 | 推定（无实跑） | 无 | 无法判定 | 否 | 不能 |

### 13.2 表末判定（Leader 要的那一句）

**存在一个格子能同时满足「拦错绑」和「零假阳」：只有 #3（`local=true` + `name 不一致` + `非合成名`）。**

但 #3 的覆盖范围**只到"异名撞位"这一子类**：

- 它拦得住 → 13 格实测症状（`min`/`ksa`/`kw1` 等的 84 B 组，`callee=intlinprog` 之类异名错绑）；
- 它拦不住 → **G1 全部三个变体都落在 #1**：①跨目录同名不同体（`203`）、②`feval`/`cellfun` 路径上的同名不同体（同样 `203`）、③同目录同名不同体（`503`）；
- 且要保住零假阳，B 必须在 #2/#4/#5/#6 上**主动让行**（合成名不校验、`local=false` 不一律拒），否则立刻假阳。

⇒ 结论：**B ≠ 0 价值，但 B 的价值只在 #3 一格**。若把 B 的验收写成"零假阳 + 能拦 G1"，则**不存在**这样的 B；若写成"零假阳 + 能拦 13 格实测的异名错绑"，则 B 可落地，且必须把 #2/#4/#5/#6 的让行条件写死。最终采纳与否由 Leader 裁决，本文件不代替裁决。

### 13.3 单列登记：`anonymous#<name>` 跨单元不唯一（平台汇总用）

| 项 | 内容 |
|---|---|
| 现象 | 匿名闭包在单元函数表里的 `display_name` 是 `anonymous#<name>`，`n` 为编译期计数器；不同单元各自都有 `anonymous#1/anonymous#2` |
| 证据 | G2 机制取证：`TABLE unit=1 slot=4 func=anonymous#2 src=1` 与 `TABLE unit=2 slot=4 func=anonymous#2 src=1` 同时出现；`CALL unit=1 id=4 local=true callee=anonymous#2` |
| 后果 | ①合成名不唯一 ⇒ 名称判据无法区分"哪个单元的 `anonymous#2`"；②若实现按名字拒绝，会误拒合法跨单元闭包调用（G2 `G2B_OK 1003` 就是合法基线）；③`src` 可区分 `src=1`（匿名）/`src=2`（命名），但跨单元退化，不能替代单元 id |
| 归属 | 缺口（伪名污染），随 D（单元 id）一并解决；不得宣称"名称判据已覆盖闭包" |

---

## 14. 可触发但未修缺口登记（fail-closed 引用）

> Leader 裁决：B **不采纳**，D 为唯一路线（依据本节 §13）。因此**凡本节登记的缺口，在任何验收/门禁判定中都按 fail-closed 处理**：缺口存在期间，相关场景**不得**判为"通过"，也不得引用任何"B 能拦"的说法。

| # | 缺口 | 现象（实测） | 证据 | B 能否覆盖 | 状态 | 归属 / 引用方式 |
|---|---|---|---|---|---|---|
| U1 | **G1 跨目录同名不同体** | 句柄在 A 建、B 调；两单元 `fnA` 体不同 ⇒ 执行 B 的体（`203`），无诊断 | §2（`G1_DIRECT/G1_FEVAL/G1_CELLFUN` 全 `203`）、§3（`CALL unit=0 id=2 local=true callee=fnA`） | **不能**（#1 格，永不触发） | 未修 | D（`TL-K13-D-UNIT-ID`）；fail-closed |
| U2 | **G1 变体：`feval`/`cellfun` 路径** | 同上错绑，经 `Closure` 旁路过一次 | §2 三行；`k13-g4-closure-bypass.md` §4 | **不能** | 未修 | D（旁路随 D 自动覆盖，见设计稿 §5.1）；fail-closed |
| U3 | **G1 变体：同目录同名不同体** | 同单元两份都声明 `fnA` ⇒ 后声明者获胜（`503`），无诊断 | §13.0（`TABLE unit=1 slot=2 func=fnA`、`CALL unit=1 id=2 local=true callee=fnA`） | **不能**（#1 格） | 未修 | D + 新增缺口 G5（单元内重名）；fail-closed |
| U4 | **84B 异名撞位组（B 唯一可覆盖的格）** | 13 格中 `min`/`ksa` 等：`CALL unit=0 id=intlinprog`、stdout 84 B（NotEnoughInputs）⇒ 执行了**异名**函数 | `S3-findings.md` 13 格表 + `compare_dump.tsv`；§13.1 #3 格 | **能**（#3 格）——但 B 已不采纳 | **未修**（不得因"B 本可拦"而不登记） | D；fail-closed。**单独登记，与 U1–U3 同级**，不得写成"已被 B 覆盖" |
| U5 | **伪名污染 `anonymous#<name>`** | 合成名跨单元不唯一（`anonymous#2` 出现在两个 unit） | §11.3、§13.3 | 不能 | 未修 | D；fail-closed |
| U6 | **G5 同单元重名不报错** | 同单元重名静默合并（见 U3 数据） | §13.0 | 不能 | **缺陷（已取 MATLAB 真值：MATLAB `103` / TL `503`，见 §16）** | D 落地时必须一并显式化；fail-closed |

### 14.1 引用模板（其他文档/报告引用本节时照抄）

> 「K13 缺口 U1–U6 均**可触发且未修**（`k13-g1-samename.md` §14，证据为冻结 exe `C6BAF980…9DDAAD` 实跑 + 诊断 exe `D0286B78…` 机制取证）。B（名字一致性校验）**已被裁决不采纳**，故 U1–U5 不得以"已有缓解"结案；凡涉及跨编译单元的函数句柄传递，一律按 fail-closed 判定，直到 D（`TL-K13-D-UNIT-ID`）落地。」

---

## 15. G5 MATLAB 真值尝试记录（**结论：无法取得真值（本轮）**）

Leader 要求：G5（同单元同名声明、后声明者获胜）必须先取 MATLAB 真值，**无真值不得定缺陷方向**。本轮尝试与结果如实登记：

### 15.1 环境事实

| 项 | 值 |
|---|---|
| MATLAB 可执行 | `D:\Program Files\MATLAB\R2026a\bin\matlab.exe`（`Get-Command matlab` 解析所得；`F:\软件开发\TensorLab\bin\win64\MATLAB.exe` **不存在**） |
| 用例目录 | `F:\软件开发\TensorLab\.tmp\k13\g5\`（`fnA.m` = `x+100`、`zb_dup.m` 声明名也是 `fnA` = `x+500`） |
| 预期要记录的量 | `pwd`、`which('fnA')`、`fnA(3)`、退出码 |

### 15.2 三次启动尝试（全部失败）

| # | 方式 | 结果 |
|---|---|---|
| A1 | `[System.Diagnostics.Process]::Start()` + 重定向 | **抛异常**：`Win32Exception: 请求的操作需要提升。`（`ERROR_ELEVATION_REQUIRED`）⇒ 进程未创建，无 raw |
| A2 | `& 'D:\...\matlab.exe' -batch "..."` 直接调用 | 返回 `EXITCODE=`（空），**stdout/stderr 均为空** |
| A3 | `cmd /c run_g5.bat`（bat 用 `%~dp0` 定位，输出重定向到文件） | `g5_stdout.txt` = 0 B、`g5_stderr.txt` = 0 B、`g5_exit.txt` = 0 B（连 `echo EXIT=%ERRORLEVEL%` 都没写出）⇒ 判定为同一提权限制，非交互会话无法提权 |

（A1 的异常文本为 PowerShell 原文；A2/A3 的"空输出"是事实描述，不是推断。bat 首版因用 ASCII 写 CE 路径导致 `cd` 失败，已改为 `%~dp0` 后重跑，结果仍为空 ⇒ 排除"路径乱码"这一原因。）

### 15.3 状态与后续

- **G5 状态：待定缺陷**（不是"缺陷"，也不是"非缺陷"）。U6 条目保持登记，判据未定。
- **不得推定补位**：不写"MATLAB 大概取 fnA.m"，也不写"TL 与 MATLAB 一致/不一致"。
- 重试所需的最小信息已备齐：用例目录 + 期望记录三项（`pwd` / `which('fnA')` / `fnA(3)`）+ **路径顺序声明**（MATLAB 中"同目录两份同名 `.m`"是病态布局，`pwd`（即该目录）是搜索路径第一项，`which` 会给出实际命中的文件；若换成 `addpath` 顺序不同，真值可能变化 ⇒ 复现必须同时记录 `path` 的前若干项）。
- 谁在有 GUI/可提权的会话里重试，直接把 `.tmp\k13\g5\run_g5.bat` 换成 `matlab -batch` 跑一遍即可，输出落同目录。

---

## 16. 更正 + G5 真值已取得（2026-12-09 03:3x，Leader 指出入口错误）

### 16.1 更正：§15 的「无法取得真值」**作废**

| | 内容 |
|---|---|
| 原表述 | §15 标题与 §15.3 写「**结论：无法取得真值（本轮）**」，理由记为"提权限制/环境不可用" |
| 反例 | Leader 指出：`bin\matlab.exe` 是**提权 stub**，正确入口是 `bin\win64\MATLAB.exe`。按此重试**一次成功**（§16.2） |
| 新表述 | 「**G5 真值已取得**：MATLAB R2026a 对同目录两份同名声明取 **`fnA.m`（按文件名匹配）**，输出 `103`，与 TL 的 `503` **相反** ⇒ **G5 是缺陷**，不是"待定"」 |
| 推翻范围 | 推翻 §15 的「无法取得」结论与其"原因"归因（原因实为**我方入口错误**，非环境限制）。§15 的三次失败尝试**保留为历史记录**，但不得再被引用为"取不到" |

### 16.2 真值运行（`win64` 入口，一次成功）

| 项 | 值 |
|---|---|
| 入口 | `D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe -batch "g5_probe"`（经 `cmd /c run_g5_win64.bat`，`cd /d "%~dp0"`） |
| 工作目录 | `F:\软件开发\TensorLab\.tmp\k13\g5\`（含 `fnA.m`=`x+100`、`zb_dup.m` 声明名也叫 `fnA`=`x+500`、`g5_probe.m` 380 B） |
| `pwd` | `F:\软件开发\TensorLab\.tmp\k13\g5` |
| `which('fnA')` | `F:\软件开发\TensorLab\.tmp\k13\g5\fnA.m` |
| `path` 第 1 项 | `F:\Documents\MATLAB`（userpath） |
| `path` 第 2 项 | `D:\Program Files\MATLAB\R2026a\toolbox\matlab\addon_enable_disable_management\matlab` |
| **`fnA(3)`** | **`103`** |
| 退出码 | **未被捕获**（`g5_win64_exit.txt` = 0 B；stdout 以 `G5_END` 结束，可判正常完成） |
| raw 三元组 | stdout `248 B` / `sha256=149313D519EF765F1921AFDB91837F15B30A23BC47C3024753E48ADA6D2A4F12`；stderr `0 B` / `sha256=E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` |

> 注：控制台预览中 `F:\杞�浠跺紑鍙慭TensorLab\...` 是 **GBK 控制台显示 UTF-8 路径**的乱码，文件内容本身是 UTF-8 原文；读法以 `which('fnA')` 的**文件名部分** `fnA.m` 为准（Python/sha 均按 raw bytes 计）。

### 16.3 G5 定论与依据

- **MATLAB 语义**：调用 `fnA` 时按 **文件名 `fnA.m`** 命中，`zb_dup.m` 虽声明了 `function y = fnA(x)`，但**不以文件名参与解析**（`which` 直接给 `fnA.m`）。
- **TL 现行行为**：同单元表只剩一条 `slot=2 func=fnA`，实跑 `503`（= `zb_dup.m` 的体 `x+500`）⇒ **TL 取后声明者、MATLAB 取文件名匹配者，方向相反**。
- ⇒ **G5 = 缺陷**（不是「待定」、也不是「非缺陷」）。修法方向（供 D 单参考，不在本单实施）：单元内合并时应**按文件名匹配优先**，或对"同单元同名多声明"显式报错，二者取一，但**必须先与 MATLAB 在同一布局下对齐判据**（本例即判据：`which` 命中 `fnA.m`、值 `103`）。
- 影响面：U6 条目状态从「待定缺陷」改为「**缺陷（已取真值）**」，判据 = `103`（MATLAB）vs `503`（TL）。

### 16.4 根因分层实验 a / b（落盘时刻**实测**：a `03:36:53.747` / b `03:37:02.143`，取 `Get-Item.LastWriteTime`）

Leader 03:34 要求把 G5 根因再切两层：**(i)** 单元内同名后者胜；**(ii)** TL 未实现「文件名 = 函数名」可见性规则（`zb_dup.m` 里声明的 `fnA` 在 MATLAB 中**根本不可见**）。两实验各建独立目录，**MATLAB 侧与 TL 侧都跑**。

| 实验 | 布局 | MATLAB R2026a | TensorLab | 结论 |
|---|---|---|---|---|
| **a** | `g5a\`：**只有** `fnA.m`（`x+100`）+ 探针 | `which('fnA')` = `F:\软件开发\TensorLab\.tmp\k13\g5a\fnA.m`；`fnA(3)` = **`103`**；`WARN0`/`WARN1` 均空 | `RA_VALUE 103`（`EXIT=0`） | **两侧一致 ⇒ 单文件场景无缺陷**（排除「只剩一个文件也坏」） |
| **b** | `g5b\`：**只有** `zb_dup.m`（主函数改名 `fnB`，文件内 local `fnA` = `x+500`）+ 探针 | `which('fnA')` = **空**；`fnA(3)` → `MATLAB:UndefinedFunction`「未定义与 'double' 类型的输入参数相对应的函数 'fnA'」；`zb_dup(3)` = **`503`**；`WARN0`/`WARN1`/`WARN2` **全空** | `RB_VALUE 503`（`EXIT=0`） | **TL 从外部调到了只作为 local 存在的 `fnA` ⇒ (ii) 成立** |

**关于 `Function name does not match file name` 一类 warning（Leader 03:35 要求）**：**未取得，原因是未出现**——`WARN0`（调用前）、`WARN1`（`fnA` 失败后）、`WARN2`（`zb_dup(3)` 成功后）三条 `lastwarn` **全空**，MATLAB R2026a 在 `-batch` 该路径下不发此类警告。故本文**不写**该 warning 原文；「文件名-函数名一致性规则」的证据改用三件可核事实：`which('fnA')` = **空** + `fnA(3)` = `MATLAB:UndefinedFunction` + 按文件名调 `zb_dup(3)` = `503`。

| 侧 | 文件 | bytes | sha256 | 退出码 |
|---|---|---|---|---|
| a / MATLAB | `g5a\mla_stdout.txt` | 151 | `A31D5C650C231C47C839014272192ADA7BEA4A97BED0BA806023CCBE8BAEC37F` | `0` |
| a / MATLAB | `g5a\mla_stderr.txt` | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | — |
| b / MATLAB | `g5b\mlb_stdout.txt` | 288 | `4E9A178A2CC774E6EABFC4E3E8694B9B9BA866F93A823ED8A42DEA2DA7A63B11` | `0` |
| b / MATLAB | `g5b\mlb_stderr.txt` | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | — |

- 退出码采法：`Start-Process -FilePath cmd.exe -ArgumentList '/c',<bat> -Wait -PassThru` 的 **`.ExitCode`**（不是 `%ERRORLEVEL%`、不往文件写 `EXIT=`）。
- 探针源码：`g5a\mla_probe.m` 393 B、`g5b\mlb_probe.m` 645 B、`g5a\zz_probe.m`（TL 侧 a）、`g5b\zz_probe.m`（TL 侧 b）108 B；启动器 `g5a\run_mla.bat` / `g5b\run_mlb.bat` 各 222 B（`cd /d "%~dp0"`、`-batch`、双流落盘）。

### 16.5 分层结论：**(ii) 是必要条件，(i) 在原格叠加**

- **若实现可见性规则**，`zb_dup.m` 里的 local `fnA` **不会进入可见函数表** ⇒ G5 原格（`fnA.m` + `zb_dup.m` 并存）就只剩 `fnA.m` 一条候选 ⇒ 应返回 `103`，与 MATLAB 一致 ⇒ **缺陷消失**。故 (ii) 是**必要条件**，且实验 b 已单独证明 TL 缺这条规则。
- (i) 只在原格里叠加：可见表里同时存在「`fnA.m` 的体」与「`zb_dup.m` 的体」两条同名声明，叠加 `names.entry().or_insert()`（同名取最小 id，G3）与单元内 `slot=2 func=fnA` 合并 ⇒ 最终 `503` 胜出。
- **提交口径**：G5 归属「**文件名-函数名可见性规则未实现**」缺陷，应**另开单**（建议名 `TL-K13-FNAME-VISIBILITY`，与 `TL-K13-D-UNIT-ID` **解耦**）；**G5 不写进 D 的验收范围**。Leader 裁决前，G5 状态写「缺陷 · 根因已分层 · 待立单」。

### 16.6 台账纠正两处（按 Leader 03:35）

| | 原表述 | 更正后 |
|---|---|---|
| 时间 | 「completed 时刻（03:44）」 | **`03:31:25`**（以看板 timestamp 为准）。03:44 是 `claim_task` 实际调用时刻，晚于板面登记，不用于对账 |
| 数据完整性 | 「33,523 B / 393 行 / sha256 未采集」 | 「**33,523 B / 393 行 / sha256 均未采集**」⇒ 该组数**事后不可核**，**与 sha 同样不作对账锚**（半套数据最危险：将来会对 33,523 B 却无 sha 可校验；`TL-BOARD-ARTIFACT-RECONCILE` 已咬过一次同类） |

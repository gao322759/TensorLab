# 树红归因（TL-TREE-RED-TRIAGE）

目标：把 6 条红项（`tl-commands/tests/adversarial.rs` 5 条 + `tl-kernel/tests/k13_toolbox_control_canary.rs` 1 条）逐条归因到「本批引入 / 既有 / 用例问题 / 不可判」，**不改任何实现、不改任何用例、不改 runner**。

---

## §0 交付物、边界与口径

### §0.1 一句话结论

**6 条红全部可判，且没有一条能判为"本批引入"。** 其中 3 条是**用例期望与 MATLAB R2026a 行为不符**（c2d 重复极点段、freqs 两处），2 条是**真实现缺陷**（`fmincon` 不可行时的返回点；`c2d` 缺 `ss` 输入分支，属我这一层），1 条是**整目录挂载下的函数绑定面**（K13 同族）。**但树仍然是红的，本单不给放行结论**；3 条"用例期望错"要不要改用例期望属判据变更，须用户裁决。

### §0.2 证据分级（本报告严格分列）

- **measured**：我本人用真实二进制 / 真 MATLAB 跑出来的原始字节，落盘在 `raw/`，带 bytes + sha256（清单 `raw/MANIFEST.tsv`，9,501 B / LF 105 / `6447BB5EEB84F14E091857432C01715002D72704CDA26E58131975B15AAC0AC9`）。
- **转引**：别人产出的日志/文档，标「转引·来源」。**runtime-lead 的自述（"build3→build4 名单不变 ⇒ 与本单无关"）不作为证据**，本报告不引用其结论，只把它产出的 cargo 日志当作"哪 5 个名字红了"的**触发线索**，随后全部由我自己重建复现。
- **inferred**：由 measured 推出的判断，逐条标 `[inferred]`。
- **不可判**：明确写出缺什么才能判。

### §0.3 边界（本单明确不做）

1. 不改 `crates/**`、不改 `toolbox/**`、不改 `tests/**`、不改 `docs/gaps.md`。
2. 不把"修哪个"写成方案；只给归因与判定。
3. 不把 exe 级复现当成"cargo test 级"结论——两者口径差异在 §1.3 写清。

---

## §1 方法：怎么做到的，以及它的极限在哪

### §1.1 为什么不直接跑 `cargo test`

`cargo test -p tl-commands --test adversarial` 需要重新编译（会把 `target/debug` 覆盖，其他人正拿它当基座），且被测 `tl-commands` 体积大。我改用**等价但无破坏**的路径：把每个失败测试里的脚本**原样抽出**成 `.m` 探针，用 CLI 跑 `exe run <probe>.m`，在三颗**已冻结的历史构建**上各跑一遍。

### §1.2 三颗构建（这就是"改前对比"的全部依据）

| 标签 | 产物 | 构建时刻 |
|---|---|---|
| `OLD1207` | `target/artifacts/tensorlab-printfg-614f2b43-20261207-211112.exe` | 2026-12-07 21:11 |
| `BUILD4` | `target/artifacts/tensorlab-build4-preserved-20261208-053516.exe` | 2026-12-08 05:35 |
| `V2FINAL` | `target/artifacts/tensorlab-v2final-C6BAF980-20261208-220605.exe` | 2026-12-08 22:06（本轮唯一受测物 `C6BAF980…`） |

### §1.3 这个方法的两个极限（必须写在前面，别让结论越界）

- **极限 A（runtime 侧可判，toolbox 侧不可判）**：`tl-kernel::Engine::mount_toolbox()` 是**从盘上挂载** `toolbox/`（`crates/tl-kernel/src/lib.rs:84-110`，逐目录 `addpath`，无 `include_str!` 内嵌）。所以三颗 exe 跑同一脚本时，**`.m` 侧永远是当前盘上那一份**，exe 差异只反映 **runmat/runtime 侧**。因此：exe 三番对比能证明"runtime 侧行为在 12-07 21:11 就如此"，**不能**证明"12-07 的 `.m` 就是这样"——后者只能靠文件 mtime（§3.2）。
- **极限 B（无版本控制）**：本机无 git CLI（`git rev-parse` 无输出、exit 255）。**无法排除**"有人在 12-08 改过 `.m` 又把 mtime 改回"。mtime 是间接证据，不是时间机器。

### §1.4 复现命令（全量）

```bat
cd /d F:\软件开发\TensorLab
node "docs\review\2026-12-09-tree-red-triage\probes\run_canary_probes.cjs"
node "docs\review\2026-12-09-tree-red-triage\probes\run_adversarial_probes.cjs"
node "docs\review\2026-12-09-tree-red-triage\probes\toolbox_mtime_census.cjs"
node "docs\review\2026-12-09-tree-red-triage\probes\raw_manifest.cjs"

"D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" -batch "cd('F:\软件开发\TensorLab\docs\review\2026-12-09-tree-red-triage\probes'); ml_check"
"D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" -batch "cd('F:\软件开发\TensorLab\docs\review\2026-12-09-tree-red-triage\probes'); ml_check2"
```

采集纪律：Node `spawnSync(..., {encoding:null})` 取原始字节（PowerShell 5.1 的 `>` 会写 UTF-16LE）；`$env:TEMP`/`$env:TMP` 指到 `F:\…\target\tmp`；跨构建比较前把 stderr 里的 `[VM n ms]` mask 成 `[VM MASKED]`。

---

## §2 六条红项逐条

> 每条的「失败原文」先给**转引·来源**（当事人产出的 cargo 日志，仅作触发线索），随后给**我自己复现到的原文**（measured）。判定只基于后者。

### §2.1 `fmincon_rejects_scalar_and_handles_infeasible_constraints` —— 真实现偏差（返回点）

- **失败原文（转引·来源 `docs/review/2026-12-08-failed-run-vars-binding/test_adversarial_fix4.log:143-144`）**：
  `panicked at crates\tl-commands\tests\adversarial.rs:78:5: fmincon infeasible x1: expected -0.5 ± 0.01, got 0`
- **我的复现（measured，`raw/adv-C5_*.out.bin`，24 B / `8CB3AB12784DBCAF902718095EAE8E873EC8D33F4B15F35C41FBFD80E45CE28F`，三颗 exe 逐字节相同）**：
  `infeas 0.0000 0.0000 -2`
- **真 MATLAB R2026a 对照（measured，`raw/ML_CHECK_v2.out.txt` 711 B / `28DBACB99F45ACB78153E0C2C86A12631883883474F57ADEED29268E05CC2176`）**：
  `ML_FMINCON_INFEAS -0.5000 0.0000 -2`（同一次运行里 MATLAB 还会打印"收敛于不可行点…找不到在约束宽容值范围内满足约束的点"）
- **判定**：**真实现偏差，不是用例错**。`exitflag=-2` 两侧一致；差异只在**返回点**：MATLAB 返回 `x=(-0.5, 0)`，TL 返回 `x=(0,0)`（即初值 `x0`，判据容差 1e-2 下等价于"没动")。
- **改前是否可考**：可考。三颗构建（12-07 21:11 → 12-08 22:06）stdout 逐字节相同；`toolbox/optim_fmincon/fmincon.m` 7,700 B、mtime **2026-12-07 03:50:33**。
- **归属**：L7（`toolbox/optim_fmincon/fmincon.m`）。**既有**。

### §2.2 `batch_optimizers_track_a_second_target` —— 整目录挂载的函数绑定面（K13 同族）

- **失败原文（转引·来源 同上 `:136-137`）**：
  `panicked at crates\tl-commands\tests\adversarial.rs:50:5: batch optimizers: unexpected error: Some("minus: array sizes are not compatible for broadcasting: broadcast: non-singleton dimension mismatch (dimension 1: 2 vs 3)")`
- **我的复现（measured，`raw/adv-C6_*.out.bin` 0 B；stderr 292 B/291 B，mask 后三颗 exe 相同）**：
  `Error (line 4): minus: array sizes are not compatible for broadcasting: broadcast: non-singleton dimension mismatch (dimension 1: 2 vs 3)`（line 4 = 探针里第一条 `ga(...)` 调用）
- **对照实验（measured，`raw/adv-C12_V2FINAL.out.txt` 37 B / `30B2E880C231E62DC1F79232E291277E8DA5495B6BF3882C5FE110DE2E41205D`）**：把 `toolbox/optim_batch/ga.m` **原样复制**到探针同目录（`probes/k13_iso/ga.m`），同一颗 `V2FINAL` 跑同一目标 ⇒ `ga_iso 3.0170 -1.0000`，**返回正确极小点**（测试期望 `(3, -1)`，容差 0.05）。
- **判定**：报错**不是 `ga` 算法错**，而是**经 `mount_toolbox` 整目录挂载时的函数绑定/解析面**（`toolbox/optim_batch/` 目录内含 5 个 `function` 声明文件）。这与已登记的 gap **K13（目录级函数解析污染）** 同族；对照实验只证明"差异来自挂载路径 vs 同目录解析"，**不构成对 K13 机制的独立证明**（机制侧已有定论：`docs/review/2026-12-08-k13-dir-func-binding/REPORT.md` 定位到 `FunctionId` 跨单元解析，责任层为 L2；此处转引其结论，不重复举证）。
- **改前是否可考**：可考。三颗构建错串逐字节相同（mask 计时后）；`ga.m` 3,955 B / mtime **2026-12-06 23:35:38**，`particleswarm.m`/`patternsearch.m` mtime 12-07 03:50，`simulannealbnd.m` 12-06 23:35。
- **归属**：K13 绑定面（机制在 L2，触发条件在 L7 目录布局）。**既有**。

### §2.3 `c2d_d2c_d2d_degenerate_cases` —— 用例期望错（把 Tustin 值当成 zoh 期望）

- **失败原文（转引·来源 同上 `:148-149`）**：
  `panicked at crates\tl-commands\tests\adversarial.rs:78:5: c2d den2: expected -1.80952 ± 0.0001, got -1.809675`
- **我的复现（measured，`raw/adv-C7_*.out.bin` 28 B / `90B5615826646B1B816ADB57E9398AA75B83B48A7B4C937CF6595CAE0DD1FCC3`，三颗 exe 相同）**：
  `1.000000 -1.809675 0.818731`
- **真 MATLAB R2026a 对照（measured，`raw/ML_CHECK_v2.out.txt`）**：
  - `ML_C2D_REPEAT_ZOH   1.000000 -1.809675 0.818731` ← **与 TL 逐位一致**
  - `ML_C2D_REPEAT_TUSTIN 1.000000 -1.809524 0.818594` ← **正好是用例期望的 -1.80952 / 0.818594**
  - 解析复核（同一文件）：`ML_ANALYTIC_ZOH_POLY 1.000000 -1.809675 0.818731`（= `(z-e^{-0.1})^2`，exact ZOH）、`ML_ANALYTIC_TUSTIN_POLY 1.000000 -1.809524 0.818594`
- **判定**：**用例期望错，TL 实现正确**。用例 `adversarial.rs:307` 注释写"重复极点：ZOH 内部回退到 Tustin"，期望值取的是 **Tustin** 的解析值；但 MATLAB R2026a 的 `c2d(...,'zoh')` 对重复极点给的是**精确 ZOH**（`(z-e^{-0.1})^2`），TL 输出与之一致到 6 位小数。用例的**前提注释与期望值互相矛盾**，且期望值与 MATLAB 相反。
- **附带发现（measured，同一探针）**：`d2c/d2d` 段 TL 给 `d2c 1.000000 2.001669 1.001670 d2d 1.000000 -0.818182`；**但这段在 MATLAB 里根本无法照原样跑**——`ML_D2C_D2D ERROR "d2c" 命令的第二个输入参数必须为字符向量或选项集`。故用例该段的期望值 `[1,2,1]` **缺少 MATLAB 依据（不可判）**；要判它，得先确定"TL 接受 `d2c(sys,Ts)` 两参数写法"本身是不是要保留的语义（属 API 口径，须用户裁决）。
- **改前是否可考**：可考。`toolbox/control/c2d.m` 2,820 B / mtime **2026-12-07 02:47:51**；三颗 exe 输出逐字节相同。
- **归属**：用例（L8 测试资产）期望值；实现侧无缺陷证据。**既有**。

### §2.4 `signal_degenerate_and_anti_cheat_cases`（freqs 段）—— 用例期望错（`freqs` 第三个实参 numel==1 时按点数 N 解释，不是频率）

- **失败原文（转引·来源 同上 `:153-154`）**：
  `panicked at crates\tl-commands\tests\adversarial.rs:78:5: freqs second system: expected 0.89443 ± 0.00001, got 0.19612`
- **我的复现（measured，`raw/adv-C9_*.out.bin` 24 B / `9C44110D6020280E93676CB3DC36243A6ABE125F6E367DCBFDFB533F62C19844`）**：
  `1.00000 0.70711 0.19612`
- **真 MATLAB R2026a 对照（measured）**：
  - `ML_FREQS_COMBINED 1.00000 0.70711 0.19612` ← **与 TL 逐位一致**
  - `ML2_FREQS_N1 numel_h=1 numel_w=1 w=10`、`ML2_FREQS_N2 numel_h=2 numel_w=2 w=[0.01;10]`、`ML2_FREQS_DEFAULT numel_h=200 w_first=0.01 w_last=10`（`raw/ML_CHECK_v3.out.txt` 372 B / `9156486EB96977A4FA7A27376FCCD74649CADD32EE07215947B89F1DC8E6ABBA`）
- **判定**：**用例期望错**。MATLAB 的 `freqs(b,a,w)` 里，**第三个实参**在 `numel == 1` 时被当作**点数 N**（等价于 `freqs(b,a,N)`），随后频点取 `logspace(0.01,10,N)`；`N=1` 时唯一频点是 `ω=10`。实测（`raw/ML_FREQS_ARGFORM.out.txt`）：`[h2,w2]=freqs([2],[1 2],1)` ⇒ `numel_w=1`、`w=[10]`、`|h|=0.1961161351`，与 TL 的 `0.19612` **逐位相同**；而 `[h1,w1]=freqs([1],[1 1],[0 1])` ⇒ `numel_w=2`、`w=[0 1]`、`|h|=[1 0.7071067812]`（第三实参元素数 ≥2 时按频率向量解释）。用例期望的 0.89443 是"把该实参当频率 ω=1"的算法，MATLAB 不这么做。

**措辞更正记录**：本节初版把该实参写成"第二个实参"（错：`freqs(b,a,w)` 里它是**第三**个实参），并写成"标量"（不精确：`freqs([1],[1 1],[1])` 这个**单元素向量**同样按 N=1 处理，实测 `w=10`、`|h|=0.09950371902`）。以本段为准，初版措辞作废、不回写历史。
- **改前是否可考**：可考。`toolbox/signal/freqs.m` 1,382 B / mtime **2026-12-07 02:52:01**；三颗 exe 逐字节相同。
- **归属**：用例期望值。**既有**。

### §2.5 `anti_cheat_two_inputs_change_outputs`（freqs 段）—— 同一用例期望错的派生

- **失败原文（转引·来源 同上 `:130-131`）**：
  `panicked at crates\tl-commands\tests\adversarial.rs:866:5: freqs must depend on the system`
- **我的复现（measured，两个独立进程）**：`raw/adv-C10_*.out.bin` 8 B / `E099AAB0FE86D466DD5D5D74B1965AF12B18F4D0026074090E6FB5EC20CD3EAB` = `0.09950`；`raw/adv-C11_*.out.bin` 8 B / `7593108ADC03DF563D3C5414DAED46269F124463AED3AB6A0710BC9F113C97C9` = `0.19612`；两者差 **0.09662 < 0.1**（断言阈值）。
- **真 MATLAB 对照**：`ML_FREQS_SCALAR1 0.09950`（同一 `ml_check` 运行），即 `|1/(1+10j)|`；TL 与 MATLAB 一致。
- **判定**：**不是独立缺陷**，是 §2.4 同一根因的派生：两边都被"`freqs` 第三个实参 `numel==1` ⇒ 点数 N=1 ⇒ 唯一频点 ω=10"这条规则缩放，差值缩到 0.09662，刚好掉到反作弊阈值 0.1 之下，于是"必须依赖系统"这条断言误伤（阈值基准的问题另见 §2.5.1）。
- **归属**：用例期望值。**既有**。

### §2.6 `k13_toolbox_control_canary`（`c2d(ss)`）—— 真实现缺陷，属 L7

- **失败原文（转引·来源：`docs/review/2026-12-06-kernel-3verdicts.md:189-190` 已记录同一现象）**：
  `=== k13_toolbox_control_canary (30 文件/33 定义) === → 2 passed; 1 failed` / `panicked at k13_toolbox_control_canary.rs:29:` / `Undefined property 'Numerator' for class ss`
- **我的复现（measured）**：
  - `raw/canary-C3_*.out.bin` 0 B、stderr 134 B、exit=1，错误原文 `Error (line 4): Undefined property 'Numerator' for class ss`（line 4 即探针里 `sysd = c2d(sys, 0.1);`）——**三颗 exe 逐字节相同**；
  - `raw/canary-C4_*.out.bin` 105 B / `FDC6A67095A862A8C1A3B16EF0F81241051485B86D89DA5D96317641CD5EE345` 把对象分开：`ss class: ss` / `tf class: tf` / `tf.Numerator -> 1` / `tf.Denominator -> 1 3 2` / 然后 `ss.Numerator` 报错 ⇒ **`tf` 对象有 Numerator，`ss` 对象没有**；
  - 另两条 canary 断言我是**独立复现通过**的：C1 `-3 -2 1 0 1 0 0 1 0`（20 B / `D72BE05C451488F094BDE17041DFA3BAAF4D65AE406F5C413210E8456598F431`）、C2 `1 3 2 1`（8 B / `3511885300088E95EAAE1FD8FAC45E3D6ECDE0EA87C027BF935DCAE85CB8EEAE`），均与用例期望一致。
- **真 MATLAB R2026a 对照（measured，`raw/ML_CHECK_v3.out.txt`）**：
  - `ML2_SS_CLASS ss`；
  - `ML2_SS_NUMERATOR ERROR 无法识别类 'ss' 的方法、属性或字段 'Numerator'`；`ML2_SS_DENOMINATOR ERROR …'Denominator'` ⇒ **MATLAB 的 `ss` 也没有这两个属性**；
  - `ML2_C2D_SS 0.904837418 0.09516258196 1 0` ⇒ `c2d(ss(-1,1,1,0),0.1)` 在 MATLAB 里是**内建实现**，输出正是 canary 期望的 `exp(-0.1)` / `1-exp(-0.1)`。
- **判定**：**真实现缺陷，责任在 L7 `toolbox/control/c2d.m`**：它在 `:24-25` **无条件**读 `sys.Numerator` / `sys.Denominator`，只覆盖 `tf` 输入；`ss` 输入直接撞属性缺失。**不是 runtime/`ss` 类的缺陷**（MATLAB 的 `ss` 同样没有该属性，TL 的报错文案与 MATLAB 语义同构）。修复方向（不在本单执行）：给 `c2d` 增加 `ss` 分支，走 `ssdata`/矩阵指数路径。
- **改前是否可考**：可考。三颗 exe 逐字节相同（12-07 21:11 就有）；`c2d.m` mtime **2026-12-07 02:47:51**；12-06 的文档已记同一现象。
- **归属**：L7。**既有**。
- **附带**：本轮同时更正 12-06 记录里"属 L7 toolbox c2d 缺陷"这一条**方向正确**，但当时未区分"`ss` 类缺属性"与"`c2d` 只用 tf 口径"——现在证据表明是后者。

### §2.7 六条汇总表

| # | 用例 | 判定 | 证据强度 | 归属层 | 本批引入？ |
|---|---|---|---|---|---|
| 1 | `fmincon_…infeasible` | **真实现偏差**（返回点 `(0,0)` vs MATLAB `(-0.5,0)`） | measured + MATLAB 对照 | L7 | 否（既有） |
| 2 | `batch_optimizers_…` | **绑定面**（整目录挂载下 `ga` 撞 `minus` 广播错；同目录副本正确） | measured + 对照实验 | 机制 L2 / 触发 L7 布局 | 否（既有，K13 同族） |
| 3 | `c2d_d2c_d2d_…` | **用例期望错**（zoh 期望写成 Tustin 值；TL = MATLAB 逐位） | measured + MATLAB 对照 | L8 用例 | 否（既有） |
| 4 | `signal_…`（freqs） | **用例期望错**（第三实参 numel==1 ⇒ 点数 N；TL = MATLAB 逐位） | measured + MATLAB 对照 | L8 用例 | 否（既有） |
| 5 | `anti_cheat_…`（freqs） | **#4 派生**（Δ=0.09662 < 阈值 0.1） | measured | L8 用例 | 否（既有） |
| 6 | `k13_toolbox_control_canary` | **真实现缺陷**（`c2d.m` 无 `ss` 分支） | measured + MATLAB 对照 | L7 | 否（既有） |

---

## §3 既有性证据链（为什么说"没有一条能判为本批引入"）

### §3.1 runtime 侧：三颗构建逐字节相同（measured）

7 个 adversarial 探针 + 4 个 canary 探针，在 `OLD1207` / `BUILD4` / `V2FINAL` 上：

```
C5  stdout_identical=true  stderr_identical_masked=true  exit_identical=true  exits=[0]
C6  stdout_identical=true  stderr_identical_masked=true  exit_identical=true  exits=[1]
C7  stdout_identical=true  stderr_identical_masked=true  exit_identical=true  exits=[0]
C8  stdout_identical=true  stderr_identical_masked=true  exit_identical=true  exits=[0]
C9  stdout_identical=true  stderr_identical_masked=true  exit_identical=true  exits=[0]
C10 stdout_identical=true  stderr_identical_masked=true  exit_identical=true  exits=[0]
C11 stdout_identical=true  stderr_identical_masked=true  exit_identical=true  exits=[0]
```

canary 四例同样：`C1/C2` stdout sha 三颗相同、`C3` 0 B + exit=1 三颗相同、`C4` stdout sha 三颗相同（明细见 `raw/canary-*.json` 与 `MANIFEST.tsv`）。

含义：**这些失败点上的 runtime 行为，在 2026-12-07 21:11 那颗构建上就已经是这个样子**，不是 12-08 某次构建改出来的。

### §3.2 toolbox 侧：本批（12-08 起）没动过 `toolbox/` 任何一个文件（measured）

`raw/toolbox-mtime-census.txt`（804 B / `F6E079269FF8A7DE161972892C69B62C0D6C2FAE20D566EA38D14CBB4B4B8155`）：

```
toolbox/ 树内文件总数 = 537
2026-12-03	6
2026-12-04	3
2026-12-06	2
2026-12-07	27
（2026-12-08、2026-12-09 两行不存在 ⇒ 0 个文件）
```

涉及实现文件：

| 文件 | bytes | mtime |
|---|---|---|
| `toolbox/optim_fmincon/fmincon.m` | 7,700 | 2026-12-07 03:50:33 |
| `toolbox/optim_batch/ga.m` | 3,955 | 2026-12-06 23:35:38 |
| `toolbox/optim_batch/simulannealbnd.m` | 1,806 | 2026-12-06 23:35:38 |
| `toolbox/optim_batch/particleswarm.m` | 2,433 | 2026-12-07 03:50:38 |
| `toolbox/optim_batch/patternsearch.m` | 3,099 | 2026-12-07 03:50:40 |
| `toolbox/control/c2d.m` | 2,820 | 2026-12-07 02:47:51 |
| `toolbox/control/d2c.m` | 4,464 | 2026-12-07 04:20:13 |
| `toolbox/control/d2d.m` | 1,552 | 2026-12-07 04:20:34 |
| `toolbox/signal/freqs.m` | 1,382 | 2026-12-07 02:52:01 |

### §3.3 文档侧的第三方时间戳（转引·来源）

`docs/review/2026-12-06-kernel-3verdicts.md:189-190` 在 **2026-12-06** 已记录：`k13_toolbox_control_canary` → `2 passed; 1 failed`，失败项为 `Undefined property 'Numerator' for class ss`。这与我今天的独立复现（§2.6）一致，时间上早于本批。

### §3.4 结论的准确措辞（不越界）

**"本轮无法证明这 6 条是本批引入"** 是 measured 支撑的；**"本轮也未能用版本控制证明它们不是本批引入"**（无 git）同样成立。两者不矛盾：我能证明的是"**12-07 21:11 的构建上、runtime 侧行为已与今天逐字节相同**，且 **12-08/12-09 没有任何 `toolbox/**` 文件被修改**"。仅此而已，不再多走一步。

---

## §4 风险与阻塞

1. **3 条"用例期望错"要不要改用例，属判据变更，须用户裁决**。我不改、也不建议改哪一边——只提供 MATLAB R2026a 的实测值。若用户裁定"以 MATLAB 为准"，这 3 条红应当消；若不裁定，树会一直红在"用例与 MATLAB 不一致"上。
2. **`fmincon` 不可行返回点是 API 语义问题**：MATLAB 返回 `x0` 之外的点（本例 `(-0.5,0)`），TL 返回 `x0`。这种差异会不会被下游当作"不可行情况下解仍然可用"？提示存在，但谁决定口径不是我能定的。
3. **`c2d(ss)` 是 L7 真缺陷，且它不是孤例**：`c2d.m` 的 `arguments` 只声明了 `sys`，未类型化，靠 `.Numerator` 探测；同类"只覆盖 tf 输入"的 `.m` 还可能有（本轮**未普查**）。
4. **`kernelLimit`/错误文本匹配类判定未被本单覆盖**（与上一单同名局限），本轮不新增。
5. **`d2c(sys,Ts)` 两参数写法是否该保留，不可判**：MATLAB 直接报参数错，用例无从对照（§2.3 附带）。
6. **本单未独立验证另外 6 条 pass 的测试**（`lsqlin`/`intlinprog`/`optimget`/`kalman`/`control_misc`/`stats`），只复现了 5 条红与 1 条 canary 红；pass 侧沿用当事人日志的 `6 passed`（转引），**未独立复核**。

---

## §5 结论

**GO-WITH-RISK（TRIAGE-COMPLETE，不放行）**

- 6 条红全部可判、全部有 measured 证据与 MATLAB R2026a 对照；
- **无一条可判为本批引入**（runtime 侧三构建逐字节相同 + `toolbox/**` 12-08/12-09 零修改 + 12-06 文档已记同一现象）；
- **但树是红的**：2 条真缺陷（L7 `fmincon` 返回点、L7 `c2d` 缺 `ss` 分支）+ 1 条绑定面（K13 同族）必须在各自 owner 处认领；3 条"用例期望错"需用户裁决是否以 MATLAB 为准改用例期望。
- 本单**未修改任何实现、用例、runner、gaps**；未对判据任何改动表态。

### §2.5.1 登记（不修）：`anti_cheat` 探针把历史残差当成了判据基准

按 Leader 2026-12-09 01:49 指示单独登记，措辞按要求：**该探针的判据基准绑定了错误实现的残差，不是"阈值不合理"。**

- 事实：`crates/tl-commands/tests/adversarial.rs:866-869` 的断言是 `|freqs_a − freqs_b| > 0.1`。这个 0.1 的量级与**当前（错误）实现**的输出残差同阶：错误实现下两值是 `0.09950` / `0.19612`（差 **0.09662**，差一点就红）；正确实现下两值应为 `0.70711` / `0.89443`（差 **0.18732**）。也就是说，这条断言能"通过"的余量，是按错误实现的残差标定的。
- 后果：判据的判别力锚定在**错误实现的残差**上，而不是锚定在**两侧真值的差**上。错值同样"依赖输入"，只是幅度被压缩了——用"差够大"来证明"依赖输入"，一旦实现偏向某个共同缩放因子，断言就会在正确方向上假红。
- 处置：本单**不修**（改断言 = 判据变更，须用户裁决），仅登记。同类形状（同一函数两组输入、输出必须差够）应一并复查其阈值来源，本轮**未逐条评估**：`c2d must depend on the system`（`:331`）、`fir2 must depend on the spec`（`:660`）、`pspectrum must depend on the signal`（`:697`）、`mle must depend on data`（`:841`）、`kalman must depend on the system`（`:814`）。
---

## §6 更正记录（2026-12-09 02:10；纯文末追加，不回写 §2.5.1 原文）

### §6.1 接受：两个数的标签作废

Leader 2026-12-09 02:01 复算指出 §2.5.1 的两个数标签错位，复核成立：

- 原措辞「错误实现差 `0.09662`」「正确实现差 `0.18732`」**作废**。
- `0.09662` = **两个 w=10 真值之差**：`2/√104 = 0.1961161351` 与 `1/√101 = 0.0995037190`，差 `0.0966124`。两者都是 MATLAB 逐字实测（`raw\ML_FREQS_ARGFORM.out.txt`：`CASE2 … w_full=10 … 0.1961161351`、`CASE3 … 0.09950371902`）。
- `0.18732` = **两个 w=1 值之差**：`2/√5 = 0.89442719` 与 `1/√2 = 0.70710678`，差 `0.1873204`。这是「把标量当频率 ω=1」的误读算法下的两个值。
- 结论：这两个数是「**w=10 解释 vs w=1 解释**」两组值之差，**不是「改前/改后」，也不是「错误实现/正确实现」**。此前我自己这么标注，错在我。

### §6.2 保留分歧（原样登记，不和解、不选边）

Leader 同一封里还有一条：`adversarial.rs:866-869`「实测 `0.51099`、修正后仍 `0.51099`、`>0.1` 前后都成立，**不构成假红**」。这条**与代码和现场实跑都不一致**，我不采信，按团队规则原样保留：

- 代码事实（`crates\tl-commands\tests\adversarial.rs:858-869`）：两个操作数分别是 `abs(freqs([1],[1 1],1))` 与 `abs(freqs([2],[1 2],1))`，**两次调用的第三个实参都是 `numel==1`**，所以在 MATLAB 语义下两值都按 N=1 走 `ω=10`：`0.0995037190` 与 `0.1961161351`，差 `0.0966124`。
- 实跑事实（`raw\ADV_ANTICHEAT_858_869.out.txt`，`target\debug\deps\adversarial-a7ac79e749dc3174.exe`，2026-12-09 02:09）：该断言**当场失败** —— `panicked at crates\tl-commands\tests\adversarial.rs:866:5: freqs must depend on the system`。
- `0.51099` 的来路可以指认：`0.7071067812 − 0.1961161351 = 0.5109906`，即「`freqs([2],[1 2],1)` 的 N=1 值」减「`freqs([1],[1 1],[0 1])` 的第二个元素（该调用 `numel==2`，真的按频率 ω=1 算）」。这不是 `:866` 的比较对象。
- 若把 `freqs` 改成「标量＝频率」语义，`0.7071068` 与 `0.8944272` 之差 `0.18732 > 0.1`，该断言转绿。**所以这条断言的通过与否随 `freqs` 的标量语义翻转，它证明不了「必须依赖系统」。** 我这边的措辞应为「**断言的判别力绑定在 `freqs` 的标量解释上**」，而不是此前写的「绑在错误实现的残差上」——后者是错标签，一并作废。
- 另一条红（Leader 指出的 `:673`）也已现场确认：`raw\ADV_SIGNAL_673.out.txt` —— `freqs second system: expected 0.89443 卤 0.00001, got 0.19612`。两条红**可以同时成立**，互不排斥。
- 处置：该分歧交 Leader 汇总、由用户裁决；本报告不选边。

### §6.3 纪律

此后不得引用 `0.09662` / `0.18732` 支撑任何「判据缺陷」结论，也不得把这两个数说成「改前/改后」。

### §6.4 三元组

- 追加前（即本段前缀）：**23,299 B / LF 243 / CRLF 0 / `596A90970EC8A7E80F74EFA5072577C378D66AF268C1EC7E4F482112BEEF6B7C`**。纯文末追加按纪律只报前缀 sha。
- 追加后三元组在本段追加完成时的回执里给出（避免把报告自身 sha 写进正文造成自指）。
- **旧值作废声明**：`23,299 B / 596A9097…BEEF6B7C` 自本段起不再代表当前态，只代表「本段追加前」的状态。

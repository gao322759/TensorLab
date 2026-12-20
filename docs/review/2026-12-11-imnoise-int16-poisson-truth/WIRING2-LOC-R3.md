# WIRING2-LOC-R3 —— 静默错值形态**成立**：`v(v==v)` 返回 9 个 1（MATLAB 为 1..9）

- 时刻：2026-12-11T05:51–05:53（本地）
- 授权：Leader 05:50「准跑，但只能用**冻结副本**，绝对不能跑 `target\debug\tensorlab.exe`（lastwarn 构建窗正在写它）」
- 执行：**只用冻结 r11 锚** `docs\review\2026-12-08-imag-juxt-truth\exe-frozen\tensorlab-DC88B52C.exe`
  （180,822,528 B / `DC88B52C25492A4B836B6C63B6251340FB2956DC3F26292161A0C00EBA443862`），**未触碰 `target\`**、未开窗、未改任何被测文件
- 探针：`.tmp\wiring2\loc11.m`（2,466 B / `C901AF43ED041118769123586271B34B2669659ACFECA797E836DCBD257D7394` / LF 51 / CR 0 / BARE_LF 51 / mtime **05:51:22.3100265**）；stdout `.tmp\wiring2\loc11.stdout.txt`（780 B / `6722CCAE…E97E53C1` / LF 20 / CR 20 / BARE_LF 0 / mtime **05:52:01.7245283**）
- **预测先写后跑**：`loc11.m` 头部注释在 05:51:22 落盘，stdout 在 05:52:01 生成，文件 mtime 顺序即证据；预测行原样保留在脚本里。

## §1 预测（跑前，原样引用）

| 格 | 表达式 (`v=(1:9)'`) | 掩码形态 | 跑前预测 |
|---|---|---|---|
| M1 | `v(v==v)` | 全 1（double） | **TL 9 个 1；MATLAB 1..9 ⇒ 静默错值**（Leader 05:50 原话："M1 我上面已写'9 个 1'"） |
| M2 | `v(v==99)` | 全 0（double） | 崩 `IndexOutOfBounds` |
| M3 | `v(v>99)` | 空 logical | TL 空；MATLAB 空 |
| M4 | `x=7; x(x>3)` | 1×1、值 1 | 得 7，**碰巧对** |
| M5 | `v(v>7)` | 第 9 位为 1 | **Leader 预测：TL 得 `v(1)`=1、MATLAB 得 9**；我另注册的反预测：`v>7` 在 9×1 上实测是 logical（`loc9` C8/C9 族）⇒ 期望 `[8;9]` |

## §2 实测（冻结锚，逐格）

| 格 | 实测 | 结论 |
|---|---|---|
| M1 | 掩码 `class=double numel=9 sum=9`；`v(v==v)` `class=double numel=9`，**values 全为 1**；`equals_v=0`、`equals_nine_ones=1` | **命中：静默错值成立** |
| M2 | `ERR RunMat:IndexOutOfBounds` | 命中 |
| M3 | `OK numel=0` | 命中 |
| M4 | `OK numel=1 val=7` | 命中（"路径错、结果碰巧对"，**非**静默错值） |
| M5 | 掩码 **`class=logical` numel=9 sum=2**；`v(v>7)` `OK numel=2`，**values = 8 9** | **Leader 的 M5 预测不成立**；我的反预测命中：`>` 在 n×1 上返回 logical、结果与 MATLAB 相同 |

## §3 结论

1. **静默错值形态成立**：`v(v==v)` 在 TL 返回 **9 个 1**，MATLAB 返回 **1..9**——不崩、不 warning、`class` 还是 double。这与 M2（同一机制的另一出口：含 0 即崩）构成"**同一机制、两种出口：崩 / 不响地错**"。**不响的那个更危险**。
2. **M1 的 MATLAB 侧真值由解析给出，非实测**：`v==v` 是全真 logical ⇒ `v(v==v) ≡ v`。本文件**不把它混进任何实测行**。
3. **M5 的预测（Leader 05:50）不成立，实测 `[8;9]` 正确**：原因是 `>` 在 n×1 操作数上返回 **logical**（`loc9` C9 同族），只有 **1×1 基**才退化成 double。**不改口径让它成立**；此格不构成缺陷，M5 反而是"向量路径正确"的正面证据。
4. **M4 不得进验收**：`x=7; x(x>3)` 得 7 与 MATLAB 相同，属"路径错、结果碰巧对"。**不得**写成静默错值，**不得**把"结果不得等于 7"写进验收——那会把合法结果判成错（Leader 05:50 已确认此口径）。

## §4 对缺口文本的影响（Leader 05:50 预授权）

缺口 1 加一句：**「另含静默错值形态（全 1 掩码）：`v=(1:9)'; v(v==v)` 在 TL 返回 9 个 1，MATLAB 返回 1..9，不崩不 warning」**。已交 platform。
其余口径不变：两条缺口分列、缺口 2 仍为「同一主因的标量分支·待 trace 确认」、任何层归属一律写「待 numeric 定位到文件+行后由 Leader 裁定」。

## §5 边界

- **未跑 `target\debug\tensorlab.exe`**（Leader 生死线）；未开构建窗；未碰 `tests\`、`toolbox\`、`predict_int16_poisson.m`；未写 `gaps.md`。
- `toolbox\image\imnoise.m` 本轮前后不变：5,627 B / `0BF2557D0960B1D4E279A2EC780B188398BB5C57B8DB3248B13DAECC4BCE36FE`。
- 已知观察：TL 的 `fprintf('%d ', w(:))` 对数组会**每个元素各打一次格式串**（M1/M5 行呈现为 `values=1 values=1 …`），属格式化行为，不影响本文件结论，未深究。

## §6 七元

见同目录 `SEVEN-ELEMENTS-WIRING2-LOC3.txt`。R1/R2 各文件**未修改**。

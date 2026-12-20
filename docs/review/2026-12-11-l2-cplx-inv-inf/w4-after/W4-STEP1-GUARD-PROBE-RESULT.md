# W4 窗后 第 1 步（35 格护栏探针）结果 — 逐字节比 = 有变化，按令即停

日期：2026-12-20（窗后首轮）｜执行人：numeric-core-lead
依据：team-leader 2026-12-20 10:56:21 消息「W4 已收窗 · 派窗后验收序」

## 0 结论（一句话）

第 1 步 **未通过逐字节相等**：35 行输出中 **2 行变化**（第 21/22 行 = 探针 `D1 Inf*1i` 与 `D2 1i*Inf`，`re=NaN` → `re=0`，`im=Inf` 不变），其余 **33/35 行逐字节相同**。
按 leader 指令「**任一位变化即停**，报变化清单，不再往下跑」——**第 2 步未执行**（CMP 20 格 / RUN2 补格 / RUN1 表 A 10 格均未跑），现在报清单待令。

## 1 输入物三元组（实算，非 Get-FileHash）

| 项 | 路径 | BYTES | LF | CR | sha256 |
|---|---|---|---|---|---|
| 冻结 exe（验收唯一用） | `docs\review\2026-12-11-l5-field-assign-autocreate\exe-frozen\tensorlab-52e5a8b0.exe` | 180,810,752 | — | — | `52e5a8b0fd7b984850bb8453dd07a0d5cb9cbbeb9c3fdc7ee3b0ae4bcefbaa6a` |
| 探针脚本 | `.tmp\stage\inv\inv_after_probe.m` | 2,954 | — | — | `cda3c44cf1a12776315d2ae55f70f15faf15306f25ab6272351770911f37e24e` |
| 护栏基线（旧件，只读） | `docs\review\2026-12-09-l2-elfun-inv-inf\raw-inv-after-r10\inv_after_probe.stdout.bin` | 1,561 | 35 | 0 | `5c0fdcbcca3a3d5adc74ab296d6b763b756a50c579071cf11de150617e21b2e4` |

- 冻结 exe 三元组与 leader 消息给出的 `tensorlab.exe 180,810,752 B @10:03:30.496 / sha256 52e5a8b0…fbaa6a` 一致（MTIME 2026-12-20 10:03:30.496）。
- 未使用 `target\` 原件；未编译；未改源码/断言。

## 2 本轮输出件（新名，未覆盖旧件）

- 命令：`tensorlab-52e5a8b0.exe run "F:\软件开发\TensorLab\.tmp\stage\inv\inv_after_probe.m"`（冻结 exe 直调）
- `EXIT=0`；stderr 15 B，内容 `[VM 1576.0 ms]` → 落盘 `w4_inv_after_probe.stderr.txt`
- 输出：`docs\review\2026-12-11-l2-cplx-inv-inf\w4-after\w4_inv_after_probe.stdout.bin`
  - **BYTES=1,557 ｜ LF=35 ｜ CR=0 ｜ sha256=`b7fd81e220891afeb24d26ccf4eb6a3eba181b648a742341b6b58df5dce1d612`**

## 3 逐字节比结果

- `BASE bytes=1,561`，`NEW bytes=1,557`，`delta = -4`
- `FIRST_DIFF_BYTE = 1022`（0-based，从 0 计）
- 行数：base 35 / new 35（一一对应，无增删行）
- **变化清单（全部差异，共 2 行）**：

| 行号 | 基线原文（含行尾字节数/sha） | 本轮原文（含行尾字节数/sha） |
|---|---|---|
| 21 | `D1 Inf*1i         re=NaN im=Inf` ｜32 B ｜`523352a6a3a5c6d3ba5d415cc208cc9e4afef6e092a963622b8b941ee5ae3d49` | `D1 Inf*1i         re=0 im=Inf` ｜30 B ｜`a1ac62010a4e8384cf8a50ae3ef284201800232ad027c118f5d6d8e2086435ff` |
| 22 | `D2 1i*Inf         re=NaN im=Inf` ｜32 B ｜`4011b21a59bca927b12d0882861136bfe3d47a75ecb78f708470d1798ccc9696` | `D2 1i*Inf         re=0 im=Inf` ｜30 B ｜`89c640f6113e6c2662c338fc89181f130324eaf4bb32f4f6415f43631f608892` |

- 每行 `NaN`(3 B) → `0`(1 B) = -2 B × 2 行 = -4 B，与整体 delta 完全吻合 ⇒ 差异只在这两行（33/35 行逐字节相同，含 E1–E5、B6/B7、C1/C2 等全部其余格）。
- `%.17g` 打印为 `0`（非 `-0`），但**位模式（符号位是否精确 +0）尚未用位探针确认**，待第 2 步/位探针实测，此处只如实记文本。

## 4 这两格是什么

- `D1 = Inf*1i`、`D2 = 1i*Inf`：改前（AFTER-R10 基线）`re=NaN im=Inf`；改后 `re=0 im=Inf`。
- 与 C 第一刀 `times.rs:724` 规则 R 的预期方向一致（`(Inf,0)×(0,1)` 闸门开 → `re = P(Inf,0) − P(0,1) = 0 − 0 = +0`，`im = P(Inf,1) + P(0,0) = +Inf`）——**仅为对照说明，不当作结论**；本次护栏比按「逐位相等」判据记为**有变化/未过**，未做任何降格解释。
- A 的改动（`asin.rs`/`atanh.rs`）不应影响这 35 格（均为实轴输入，不进复数分量分支）；是否确实无涉，待第 2 步 A 专属格实测。

## 5 当前状态（按令即停）

- 第 1 步已跑完并留证；**第 2 步未开跑**（CMP 20 格 / RUN2 补格 / RUN1 表 A 10 格均未跑）。
- 未改任何源码/断言/尺子；未编译；未取 target 指纹；旧件全部未覆盖。
- 待 leader 指令：这两格变化是否为预期内、可否继续第 2 步（或先补位探针确认 `re` 为精确 `+0`）。

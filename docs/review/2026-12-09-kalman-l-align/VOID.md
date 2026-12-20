# VOID —— 本目录为作废残留，**不得作证据引用**

- 对应任务：`TL-L7-KALMAN-L-ALIGN`（"L7：kalman 增益 L 与协方差 P 同源（连续式），三规模逐元素对齐 R2026a"）
- 状态：**已于 2026-12-09 02:54 由 team-leader **撤销**（cancelled）
- 撤销原因（Leader 原文要点）：该单要求改 `kalman` 的 L，**与 `docs\gaps.md:150` K51 的既有范围裁决冲突**——K51 写明「归属：V2.0（Control System Toolbox）——本轮不修实现、不开单（Leader 2026-12-07 13:27 裁决）」。
- 是否修改了主树：**曾短暂修改 1 行，已反向还原**。
  - 变动窗口：`2026-12-09 02:54:00–02:54:30`（本地 UTC+8，约 30 秒），文件 `toolbox\control\kalman.m`；
  - 改动内容：`:41` `L = P * c / (R + c * P * c);` → `L = P * c / R;`（`:84` 未动）；
  - **无任何"改后运行"**；
  - 还原后 `toolbox\control\kalman.m` = 2,140 B / `5071E7415417D60B1CCCFF659EE532F044350C8A4518C5474F1129C3EDAAD51E`（与改前同 sha；由非当事人 platform-eng-lead 复核）。
  - ⇒ **不得**把本目录或该窗口读作"kalman 已被修过"。
- 目录内容：`TL_L_PRE.out.txt`（521 B）——改前 baseline，与 `docs\review\2026-12-09-kalman-pl\probes\TL_KALMAN_PL.out.txt` 逐位相同，仅作**该窗口曾发生**的痕迹保留。
- 使用限制：
  - 本目录**不进**任何台账、**不进** `TL-FINAL-REGATE` 的产物清单；
  - 本目录**不产出**任何结论；kalman 的正式结论在 `docs\review\2026-12-09-kalman-pl\REPORT.md`；
  - 后续若用户裁决 ⑧ 将 K51 提前到本轮，须**另开新单**实施，不复用本目录。

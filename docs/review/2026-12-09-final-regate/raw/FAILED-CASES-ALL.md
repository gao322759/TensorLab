# 全部 failed 用例逐条（32 段，共 10 条）

生成时间：2026-12-09 21:11:06；数据源＝各段归档报告表格行（`**FAIL**`）逐字抄录。

| # | 段 | 类别 | 用例 id | 函数 | TL 输出 | MATLAB 输出 | 差异 detail 原文 | 分诊 |
|---|---|---|---|---|---|---|---|---|
| 1 | 03 | control | `zp2ss-normal-1` | zp2ss | ok | ok | A2: abs=3.551e+0 rel=7.101e-1; C2: abs=5.918e-1 rel=5.918e-1 | 存量：`docs\review\2026-12-08-full-frozen-rerun.md` 第 159–162 行 #1–#4 |
| 2 | 03 | control | `zp2ss-normal-2` | zp2ss | ok | ok | A2: abs=5.858e-1 rel=1.953e-1; C2: abs=5.858e-1 rel=4.142e-1 | 存量：`docs\review\2026-12-08-full-frozen-rerun.md` 第 159–162 行 #1–#4 |
| 3 | 03 | control | `zp2ss-normal-3` | zp2ss | ok | ok | A2: abs=8.536e+0 rel=1.219e+0; C2: abs=7.113e+0 rel=1.778e+0 | 存量：`docs\review\2026-12-08-full-frozen-rerun.md` 第 159–162 行 #1–#4 |
| 4 | 03 | control | `zp2ss-boundary-5` | zp2ss | ok | ok | A2: abs=1.200e+2 rel=1.091e+1; B2: abs=1.000e+0 rel=1.000e+0; C2: abs=1.096e+2 rel=1.827e+1 | 存量：`docs\review\2026-12-08-full-frozen-rerun.md` 第 159–162 行 #1–#4 |
| 5 | 24 | optimization | `fmincon-boundary-5` | fmincon | ok | ok | x: abs=9.183e-4 rel=9.183e-4 | 存量（TL-RERUN-10FAIL-TRIAGE） |
| 6 | 24 | optimization | `lsqlin-boundary-5` | lsqlin | ok | ok | x: abs=1.750e+0 rel=5.000e-1 | 存量（TL-RERUN-10FAIL-TRIAGE） |
| 7 | 30 | stats | `glmfit-normal-1` | glmfit | ok | ok | b: abs=4.762e-1 rel=5.000e-1 | 存量（TL-RERUN-10FAIL-TRIAGE） |
| 8 | 30 | stats | `glmfit-normal-2` | glmfit | ok | ok | b: abs=8.611e+1 rel=5.639e-1 | 存量（TL-RERUN-10FAIL-TRIAGE） |
| 9 | 30 | stats | `glmfit-normal-3` | glmfit | ok | ok | b: abs=1.244e-1 rel=2.685e-1 | 存量（TL-RERUN-10FAIL-TRIAGE） |
| 10 | 30 | stats | `glmfit-boundary-5` | glmfit | ok | ok | b: abs=1.043e+2 rel=5.406e-1 | 存量（TL-RERUN-10FAIL-TRIAGE） |

## 说明

- 10 条全部是 `tl=ok / ml=ok` 的**数值差异**，不是崩溃、不是报错不一致。
- 与 `TL-RERUN-10FAIL-TRIAGE` 的 10 条（zp2ss×4 / glmfit×4 / fmincon×1 / lsqlin×1）**逐条对得上**。
- **本轮未修复任何一条**，也未改任何用例 `tol`。

# MANIFEST — 冻结验收物（exe + 32 段对拍报告）

> **本文件的作用：把「唯一存在的验收物」变成「可回取的验收物」。**
> 昨天（2026-12-09）的死结是：换掉 exe ⇒ 报告整份作废，且该 exe 无法由 HEAD 重建。
> **另存一份之后，换 exe 不再是「失去」，只是「切换」** —— 旧代仍可查、可复跑、可作对照。**不可逆 → 可逆。**

创建时刻：**2026-12-10 07:00:47 ~ 07:01:02**（team-leader 2026-12-10 06:59 指令，构建窗口开启的前置条件）

---

## §1 冻结 exe（旧代·上一代冻结验收物）

| 位置 | bytes | sha256 | mtime |
|---|---:|---|---|
| **源** `F:\软件开发\TensorLab\target\debug\tensorlab.exe` | 180847104 | `bb986306a5732a154d307afdee85ad4931a30773b3aad7c7f3ca8d8330cd79de` | 2026-12-09 08:44:36.129 |
| **副本** `docs\review\2026-12-09-final-regate\exe-frozen\tensorlab-BB986306.exe` | 180847104 | `bb986306a5732a154d307afdee85ad4931a30773b3aad7c7f3ca8d8330cd79de` | 2026-12-09 08:44:36.129 |

**复制后断言（不复采的复制不算固化）**：

| 断言项 | 结果 |
|---|---|
| 字节数相等 | **True ** |
| sha256 相等 | **True ** |
| 逐字节全等（Base64 全文比对） | **True ** |
| 等于预期 BB986306…79DE | **True ** |

---

## §2 目录统计（R2：件数是移动目标，T 与 N 取自同一次测量）

**在 2026-12-10 07:02:53.441 测得**：

| 范围 | 件数 | 总字节 |
|---|---:|---:|
| `exe-frozen\` 全目录（递归，含 exe 与本 MANIFEST） | 37 | 181850158 |
| `exe-frozen\compare-32\`（36 份段报告，含 4 份 rerun） | 36 | 1003054 |

**32 段主件**：32 件 / **884,132 B**；**4 份 rerun**：4 件 / **118,922 B**；合计 36 件 / **1,003,054 B**。

---

## §3 32 段逐段数字（取自各报告自身「汇总」表，platform 复算）

| # | 文件 | bytes | sha256(前 8) | 用例 | PASS | FAIL | WARN | KNOWN | KNOWN-CASE | SKIP | TIMEOUT | CRASH |
|---|---|---:|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | `toolbox-report_seg01_audiovideo.md`  | 20122 | `7a362cd1` | 54 | 53 | 0 | 1 | 0 | 0 | 0 | 0 | 0 |
| 2 | `toolbox-report_seg02_configtools.md`  | 7061 | `6fafbf63` | 7 | 2 | 0 | 5 | 0 | 0 | 0 | 0 | 0 |
| 3 | `toolbox-report_seg03_control.md`  | 51828 | `9b1bbdf7` | 220 | 143 | 4 | 34 | 0 | 4 | 35 | 0 | 0 |
| 4 | `toolbox-report_seg04_datafun.md`  | 42252 | `1cb54feb` | 166 | 159 | 0 | 7 | 0 | 0 | 0 | 0 | 0 |
| 5 | `toolbox-report_seg05_datatypes.md`  | 19572 | `78fcd1b9` | 77 | 77 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 6 | `toolbox-report_seg06_elfun.md`  | 47607 | `39e432c4` | 200 | 200 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 7 | `toolbox-report_seg07_elmat.md`  | 29602 | `1b86635f` | 126 | 121 | 0 | 0 | 0 | 0 | 5 | 0 | 0 |
| 8 | `toolbox-report_seg08_funfun.md`  | 68149 | `f1ed3fbe` | 244 | 243 | 0 | 1 | 0 | 0 | 0 | 0 | 0 |
| 9 | `toolbox-report_seg09_general.md`  | 8627 | `90e3240e` | 21 | 21 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 10 | `toolbox-report_seg10_graphics.md`  | 13939 | `b85ba721` | 42 | 42 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 11 | `toolbox-report_seg11_image.md`  | 40925 | `a430998f` | 196 | 122 | 0 | 29 | 40 | 0 | 5 | 0 | 0 |
| 12 | `toolbox-report_seg12_images.md`  | 20043 | `015cc2a1` | 58 | 58 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 13 | `toolbox-report_seg13_images_nongraphics.md`  | 5798 | `acec8a27` | 7 | 7 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 14 | `toolbox-report_seg14_indexing.md`  | 5755 | `a6ddea59` | 7 | 7 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 15 | `toolbox-report_seg15_io.md`  | 33456 | `016c8b0e` | 91 | 91 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 16 | `toolbox-report_seg15_io_rerun.md` （rerun，不计入 32 主件合计） | 33456 | `9a4b7be5` | 91 | 91 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 17 | `toolbox-report_seg16_iofun.md`  | 13275 | `f576fd63` | 35 | 35 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 18 | `toolbox-report_seg16_iofun_rerun.md` （rerun，不计入 32 主件合计） | 13275 | `0525c7a4` | 35 | 35 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 19 | `toolbox-report_seg17_lang.md`  | 16391 | `9224073d` | 49 | 49 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 20 | `toolbox-report_seg17_lang_rerun.md` （rerun，不计入 32 主件合计） | 16391 | `580dc322` | 49 | 49 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 21 | `toolbox-report_seg18_matfun.md`  | 81850 | `77a1315d` | 259 | 252 | 0 | 7 | 0 | 0 | 0 | 0 | 0 |
| 22 | `toolbox-report_seg19_mathvalidator.md`  | 9712 | `59850c82` | 28 | 28 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 23 | `toolbox-report_seg20_matlab_im.md`  | 9370 | `72913b3d` | 14 | 14 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 24 | `toolbox-report_seg21_matlab_sci.md`  | 29055 | `23a8498e` | 79 | 79 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 25 | `toolbox-report_seg22_numerics.md`  | 12072 | `f18cade6` | 21 | 15 | 0 | 1 | 0 | 0 | 5 | 0 | 0 |
| 26 | `toolbox-report_seg23_ops.md`  | 22228 | `c1e81eb6` | 91 | 85 | 0 | 6 | 0 | 0 | 0 | 0 | 0 |
| 27 | `toolbox-report_seg24_optimization.md`  | 26182 | `6b025ca0` | 74 | 43 | 2 | 5 | 0 | 0 | 24 | 0 | 0 |
| 28 | `toolbox-report_seg25_oss.md`  | 16885 | `65da5afb` | 63 | 63 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 29 | `toolbox-report_seg26_polyfun.md`  | 38269 | `70c64a58` | 147 | 147 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 30 | `toolbox-report_seg27_signal.md`  | 27942 | `53a817f2` | 137 | 91 | 0 | 31 | 0 | 0 | 15 | 0 | 0 |
| 31 | `toolbox-report_seg28_sparfun.md`  | 55822 | `b6066f62` | 252 | 252 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 32 | `toolbox-report_seg28_sparfun_rerun2.md` （rerun，不计入 32 主件合计） | 55800 | `6ee83fe6` | 252 | 252 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 33 | `toolbox-report_seg29_specfun.md`  | 41802 | `c8b91e6c` | 182 | 182 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 34 | `toolbox-report_seg30_stats.md`  | 24461 | `d1cd64d8` | 119 | 77 | 4 | 23 | 0 | 0 | 15 | 0 | 0 |
| 35 | `toolbox-report_seg31_strfun.md`  | 24018 | `b0018fc6` | 98 | 98 | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| 36 | `toolbox-report_seg32_timefun.md`  | 20062 | `6f9f9894` | 77 | 74 | 0 | 3 | 0 | 0 | 0 | 0 | 0 |

---

## §4 32 主件合计与八桶自洽（本次独立复算，未抄 FINAL）

| 指标 | 值 |
|---|---:|
| 用例（分母） | **3,241** |
| PASS | **2,930** |
| FAIL | **10** |
| WARN | **153** |
| KNOWN | **40** |
| KNOWN-CASE | **4** |
| SKIP | **104** |
| TIMEOUT | **0** |
| CRASH | **0** |
| **八桶相加** | **3,241** |
| **= 用例数？** | **是（3,241 = 3,241）** |

> 与 FINAL 记录 `2930 / 10 / 153 / 40 / 4 / 104` **逐项一致** —— 但**这是从 36 份原始报告重新解析得到的独立结果**，不是抄写。

**本代其余全局数字（来源 FINAL-REPORT.md，本清单不复算）**：`accepted_invalid = 95`；`MF_PASS = 29`；`MF_WARN = 11`。

---

## §5 使用规则（team-leader 2026-12-09 口径）

1. 本目录中的 exe 是 **「上一代冻结验收物」**，与 `2930/10/153/40/4/104` 那份报告**严格绑定**（同一 exe + 同一 m 树）；
2. 新 exe 生成后为 **「下一代验收物」**，**两份都在账上**；
3. **不许出现「新旧混用却不标代」** —— 任何引用数字必须写明代次与对应的 exe sha；
4. **本目录只读**：不得在此目录内跑 compare、不得改写段报告；
5. 段报告含非确定内容（`tl-<8位>-<6位>` 归档戳；seg01/12/15/16/20/21 另含 `tempname()` 具名）⇒ **两份 bytes 相同而 sha 不同是正常的**，判等要比 sha 不能只比 bytes。

---

## §6 已知的段级特殊情形（不标出来会误读）

| 情形 | 说明 |
|---|---|
| **seg28 的生效版是 `seg28_sparfun_rerun2.md`** | 主件 `seg28_sparfun.md`（55,822 B / 21:02:57）是初版；rerun2（55,800 B / 21:53:02）是最终归档版，**FINAL 采信 rerun2**。两份数字都是 `252/252/0/0`，**但只有 rerun2 与守卫 9/9 PASS 那次实跑对应** |
| **seg15 / seg16 / seg17 的 rerun 与主件字节相同** | 3 组均为 `bytes` 完全相同（33,456 / 13,275 / 16,391），说明重跑得到同一结果；**sha 不同仅因归档时间戳**（见 §5 第 5 条） |
| **seg11 的 KNOWN=40** | 全部 KNOWN 集中在这一段（image），不是分散在 32 段 |
| **seg03 / seg24 / seg30 是 FAIL 的来源** | 10 条 FAIL = seg03 4 + seg24 2 + seg30 4 |

---

## §7 复算命令

```powershell
# exe 三元组
$p="docs\review\2026-12-09-final-regate\exe-frozen\tensorlab-BB986306.exe"
(Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToLower()
(Get-Item -LiteralPath $p).Length

# 段报告逐件 sha（与 src 对照）
Get-ChildItem "docs\review\2026-12-09-final-regate\exe-frozen\compare-32" -File |
  ForEach-Object { "{0} {1} {2}" -f $_.Name, $_.Length, (Get-FileHash $_.FullName -Algorithm SHA256).Hash.ToLower() }
```

**per-file 断言结果**：36 / 36 件 sha256 与源逐件相等（`bad = 0`），见创建时输出 `PER_FILE_ASSERT bad=0`。

---

## §8 与 FINAL 的关系

本文件是**载体清单**，不是结论。所谓「32/32 段对拍描述的是 **exe + 变更前 m 树**」这一点不因固化而改变；
**固化只保证「这份 exe 与这份报告都还在」，不保证「它们描述的是当前树」。**

测量时刻（R2）：**在 2026-12-10 07:02:53.486 测得**上方 §2 的两个件数 —— 与字节数取自同一次测量。

---

## §1b 本目录的不可变件（immutable · 冻结于 2026-12-10 07:04:43）

**`tensorlab-BB986306.exe` 自 2026-12-10 07:04:43 起为 immutable。**（team-leader 硬指令）

- **不得覆盖、删除、移动、重命名**；**不得从 `target\debug\` 重新复制过来覆盖它**。
- 它是旧代唯一锚点，本目录后续任何新增件都不得碰它。
- **任何人引用旧代，一律引本路径 + `BB986306A5732A154D307AFDEE85AD4931A30773B3AAD7C7F3CA8D8330CD79DE`** ——
  **不要指向 `target\debug\tensorlab.exe`**（那是构建产物，下一代构建完成即被覆盖）。
- **属性实测**（在 2026-12-10 07:05:41.460 测得）：
  - `size = 180,847,104 B`
  - `mtime = 2026-12-09 08:44:36.129`（`Copy-Item` 保留的**源 mtime**）
  - `ctime = 2026-12-10 07:00:47.463`（**复制创建时刻**）
  - `sha256 = BB986306A5732A154D307AFDEE85AD4931A30773B3AAD7C7F3CA8D8330CD79DE`
  - 口径提醒：mtime 与 ctime 是两个不同的量，**不要合并成一个"文件时间"**（沿用 exe-ledger L-1 的口径提醒）。
- **新代命名规则**：一律 `tensorlab-<新sha前8>.exe`，**独立文件名**入本目录，**绝不覆盖旧件**。

### 本目录写入清单（谁写什么，按顺序）

| 顺序 | 文件 | 何时 | 写入方 | 性质 |
|---|---|---|---|---|
| 1 | `tensorlab-BB986306.exe` | 07:00:47.463 | platform-eng | 旧代副本，**现 immutable** |
| 2 | `compare-32\*.md`（36 件） | 07:00:50–07:01:02 | platform-eng | 旧代对应报告，**只读** |
| 3 | `MANIFEST.md` | 07:02:54.573（本节 07:0x 追加） | platform-eng | 载体清单，可追加 |
| — | `_rows.xml`（已删除） | 07:02:15.657 建 → 07:03:5x 删 | platform-eng | **临时中间件**：解析 36 份报告「汇总」表得到、仅供生成 §3 表格；删后可由同一脚本完整重建，**删除它不影响任何可回取性**（其全部数据已固化为本文件 §3 的表格行） |
# 153 条 WARN 的构成 —— 减 95 条 `accepted_invalid` 后余 58 条（机器生成）

> 来源：`raw\toolbox-report_seg01..32*.md` 共 32 份段副本（**每份只含本段用例**），逐行读 `| 用例 | 类型 | 代码 | TensorLab | MATLAB | 判定 | 说明 |` 的第 6 列判 WARN、第 7 列按文案分类。
> 本文件全部数字由脚本累加得出，**无手抄**。生成方式见文末「复算」。

## 1. 总表

| 类别 | 文案判据（`说明` 列） | 条数 | 定性 |
|---|---|---:|---|
| ccepted_invalid | 含「TensorLab 接受了越界输入（未报错）」 | 95 | **非缺陷性差异**（MATLAB 接受而 TL 也接受；但见 K64/K65 的 identifier 面） |
| 	l_strict | 含「MATLAB 接受了该输入」 | 32 | **TL 过严**：TL 报错、MATLAB 接受 ⇒ 需逐个判「TL 该不该报」 |
| ml_err | 以「MATLAB 报错：」开头 | 23 | **MATLAB 侧失败**：TL 成功、MATLAB 报错 ⇒ 多数是**用例期望写错**或环境状态差异 |
| oth_err | 含「双方均报错」 | 0 | **恒为 0**：	oolbox_compare.mjs:718 的 	l.ok 分支先拦截，走不到 :745-752 |
| other | 其余（数值一致但形状不同） | 3 | 形状层差异（indpeaks 三个正常用例） |
| **合计** | | **153** | 校验：95 + 32 + 23 + 0 + 3 = 153 |

**两支核对**：`warn=153` = `accepted_invalid` 95 + **本轮这 58 条**（32 + 23 + 0 + 3）。58 与 95 互斥、无重叠（分类按 `说明` 列文案互斥判定）。

## 2. 逐段表（仅列 warn>0 的 13 段；另 19 段为 0）

| 段 | warn | acc | tl_strict | ml_err | both_err | other |
|---|---:|---:|---:|---:|---:|---:|
| seg01 | 1 | 0 | 1 | 0 | 0 | 0 |
| seg02 | 5 | 0 | 0 | 5 | 0 | 0 |
| seg03 | 34 | 14 | 9 | 11 | 0 | 0 |
| seg04 | 7 | 2 | 0 | 5 | 0 | 0 |
| seg08 | 1 | 0 | 1 | 0 | 0 | 0 |
| seg11 | 29 | 24 | 5 | 0 | 0 | 0 |
| seg18 | 7 | 0 | 7 | 0 | 0 | 0 |
| seg22 | 1 | 0 | 0 | 1 | 0 | 0 |
| seg23 | 6 | 6 | 0 | 0 | 0 | 0 |
| seg24 | 5 | 3 | 2 | 0 | 0 | 0 |
| seg27 | 31 | 27 | 0 | 1 | 0 | 3 |
| seg30 | 23 | 18 | 5 | 0 | 0 | 0 |
| seg32 | 3 | 1 | 2 | 0 | 0 | 0 |
| **合计** | **153** | **95** | **32** | **23** | **0** | **3** |

## 3. 三类各自的定性与处置（不得合并成「58 条缺陷」报出去）

- **`accepted_invalid` 95**：见 `WARN-ACCEPTED-INVALID-01.tsv`（97 行＝1 注释＋1 表头＋95 数据），三态已逐条分诊（期望写错 63 / 不可判 10 / TL真缺陷 21 / 待双侧原文 1）。**它不是缺陷数**。
- **`tl_strict` 32**：TL 报错但 MATLAB 接受。**这 32 条才是「TL 可能过严」的候选面**，逐条需判「TL 的校验是否比 MATLAB 多出了不该有的限制」。样本见下。
- **`ml_err` 23**：MATLAB 报错而 TL 成功。**这批大概率是用例期望写错或 MATLAB 侧状态残留**（`addpref` 族是最典型：MATLAB 侧「预设项已存在」是上一次运行残留）。**不得写成「TL 比 MATLAB 强」**——它同样可能是 TL 缺少该校验。
- **`other` 3**：`findpeaks-normal-1/2/3`，数值一致但**形状不同**。形状差异是真实可观察差异，登记但不在本轮修。
- **`both_err` 0**：不是因为「没有双方都报错的用例」，而是因为**这类用例在 `:718` 就被 `tl.ok` 分支判掉了**（TL 报错 ⇒ 走 else，`ml.ok` 为假 ⇒ 不给 verdict ⇒ 默认 PASS）。**该类真实条数为 756**，见 `PASS-BOTH-ERROR-NO-ID-COMPARE.md`。

## 4. 样本原文（逐字，取自段报告）

### tl_strict
- seg01 | `avifinfo-abnormal-6` | TensorLab 按预期报错：expected at least 1 args, got 0；MATLAB 接受了该输入
- seg03 | `parallel-abnormal-6` | TensorLab 按预期报错：LoadMember on non-object；MATLAB 接受了该输入
- seg03 | `parallel-abnormal-7` | TensorLab 按预期报错：LoadMember on non-object；MATLAB 接受了该输入
- seg03 | `series-abnormal-6` | TensorLab 按预期报错：LoadMember on non-object；MATLAB 接受了该输入
- seg03 | `series-abnormal-7` | TensorLab 按预期报错：LoadMember on non-object；MATLAB 接受了该输入

### ml_err
- seg02 | `addpref-normal-1` | MATLAB 报错：MATLAB:addpref:PreferenceAlreadyExists 预设项 "a" 已存在于组 "tl_addpref_n1" 中。
- seg02 | `addpref-normal-2` | MATLAB 报错：MATLAB:addpref:PreferenceAlreadyExists 预设项 "v" 已存在于组 "tl_addpref_n2" 中。
- seg02 | `addpref-normal-3` | MATLAB 报错：MATLAB:addpref:PreferenceAlreadyExists 预设项 "s" 已存在于组 "tl_addpref_n3" 中。
- seg02 | `addpref-boundary-4` | MATLAB 报错：MATLAB:addpref:PreferenceAlreadyExists 预设项 "p" 已存在于组 "tl_addpref_b1" 中。
- seg02 | `addpref-boundary-5` | MATLAB 报错：MATLAB:addpref:PreferenceAlreadyExists 预设项 "n" 已存在于组 "tl_addpref_b2" 中。

### other
- seg27 | `findpeaks-normal-1` | shape mismatch（数值一致，形状不同）
- seg27 | `findpeaks-normal-2` | shape mismatch（数值一致，形状不同）
- seg27 | `findpeaks-normal-3` | shape mismatch（数值一致，形状不同）

### acc
- seg03 | `acker-abnormal-7` | TensorLab 接受了越界输入（未报错）
- seg03 | `bode-abnormal-6` | TensorLab 接受了越界输入（未报错）
- seg03 | `bodemag-abnormal-6` | TensorLab 接受了越界输入（未报错）
- seg03 | `dlqr-abnormal-6` | TensorLab 接受了越界输入（未报错）
- seg03 | `dlqr-abnormal-7` | TensorLab 接受了越界输入（未报错）

## 5. 结论

1. **58 = 32（tl_strict）+ 23（ml_err）+ 0（both_err）+ 3（other）**，与 153 − 95 逐条对齐，SUMCHECK=153。
2. **`warn=153` 在报告里必须按这五类分列**，只报总数等于黑箱；其中只有 `accepted_invalid` 的 21 条（MATLAB 明确报错）与 `tl_strict` 的 32 条是「TL 侧可能有问题」的面，**其余 100 条不是 TL 缺陷**。
3. **`both_err=0` 是尺子的假零**：不是不存在，是被 `:718` 提前判定成 PASS 了 756 条。

## 6. 复算

```powershell
$raw = "F:\软件开发\TensorLab\docs\review\2026-12-09-final-regate\raw"
Get-ChildItem -LiteralPath $raw -Filter "toolbox-report_seg*.md" |
  Where-Object { $_.Name -notmatch "_rerun" } | Sort-Object Name |
  ForEach-Object {
    $lines = [IO.File]::ReadAllLines($_.FullName, [Text.Encoding]::UTF8)
    foreach ($ln in $lines) {
      if ($ln -notmatch "^\|\s*`") { continue }
      $c = $ln.Split("|"); if ($c.Count -lt 8) { continue }
      if (($c[6] -replace "\*","").Trim() -ne "WARN") { continue }
      "{0}`t{1}`t{2}" -f $_.Name, ($c[1] -replace "`","").Trim(), $c[7].Trim()
    }
  }
```

## 7. 边界（防误读）

- 本表只覆盖 **WARN 桶内部**，不改变任何 verdict、不进八桶、不需要重跑 compare。
- 32 份段副本中有 3 组 `_rerun`（seg15/16/17），本表**只用主份**，`_rerun` 份与主份同字节（已核对 33,456 / 13,275 / 16,391 B 相同），不重复计数。
- `docs\testing\toolbox-report.md` **未被本表使用**（它是覆盖写产物，现版仅含 seg32 一段 77 行）。

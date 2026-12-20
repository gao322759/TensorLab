# 门关态回归基线 · R2（增补三条款）

本文件**不替代** R1，也不覆盖 R1 的任何数字。

- 被增补件：`BASELINE-DOOR-CLOSED.md`（R1）6,834 B / LF 104 / CR 0 / A(UTF8)=104 / sha256 `64875591F5F3DA092809AC872984790B1402E75D42814B3C04A86FF623181E0C`
- R1 已转只读；本 R2 只做**增补**：加三条使用约束 + 一条由基线内部证据升级的结论。**不改 R1 任何数字、不改 R1 任何格原文、不重采。**
- 引用规则：**R2 与 R1 必须配对引用**（分母 11 的集合定义在 R1 §1、§3；形态逐格原文在 R1 §2；三元组在 R1 §5）。单独引用 R2 视为引用不完整。

---

## 条款一 · 范围限定（引用本基线时必须同带的句子）

本基线的覆盖范围 = **11 格 char 输入探针**（P1-A 九格 A1–A9 + P1-B 可达两格 B1 qqplot、B2 mvnrnd）。

它证明的是「**这 11 格**在门关态下逐字未变」，**不是**「既有行为完全未变」。

- 不含：其它 8 个 P1 点、非 char 输入路径、零/负尺寸、GPU 路径、F64 存储分支、`fitdist:1351` 吞错误点。
- **产物存在 ≠ 覆盖范围**：本件在盘不能推出全层回归已覆盖。
- 任何下游若把它当作全域回归凭据（例如「构建后跑过基线 ⇒ 既有行为没坏」），属越界使用。

## 条款二 · 判据（格级三项，进程 exit 不作格级判据）

窗口开启后的对比，**判这三项，任一变化即判「门关态被改动」**：

1. **抛出 ↔ 不抛**（`caught` 与否；R1 实测 11/11 全抛出，无 `NO_ERROR` 行）
2. **`identifier` 全串**逐字相同
3. **`message` 全串**逐字相同（含双前缀层数与附加子句，见条款三）

明确禁止：**单进程 `exit=0` 是进程级观测量，不能拿来当任何一格的判据**，也不能用「进程跑通了」代替格级比对。
补充：mismatch 判定以「任一字不同」为界，不做归一化、不做去前缀后比较、不按「差个前缀不算差」放过。

## 条款三 · 三种叠加深度逐字比（禁用「都是双前缀」这句结论）

R1 §2 已逐格分列，此处上升为约束：

| 深度形态 | 格 | 额外层原文 |
|---|---|---|
| 纯双前缀 | A1 corr、A3 tsne、A4 boxplot、B1 qqplot、B2 mvnrnd | 无 |
| 双前缀 + 附加子句 `invalid input:` | A5 filter2(图像位)、A6 filter2(核位) | `filter2: invalid input: filter2: …` |
| 双前缀 + 附加子句 `cannot retain X/Y data:` | A7 histogram2(X 位)、A8 histogram2(Y 位) | `histogram2: cannot retain X data: …` / `cannot retain Y data: …` |
| 反向：无前缀 | A2 histcounts | 无（identifier 为裸名 `histcounts`） |
| 单前缀 | A9 sub2ind | 无 |

**「都是双前缀」这句话不许再出现在任何结论里**——叠加深度不同即不同形态，逐字比、按形态计数，不按族合并。

---

## 由基线内部证据升级的一条结论

**A5 与 A6 的输出逐字完全相同**（R1 采集件 `TL_door_closed_baseline_chk_door_closed_baseline.stdout.bin`，1,483 B / `E787A5554013DE5AB16360612B076DD5E603F5647748B1F2B3386230135A8FA8`，第 5、6 行）：

```
A5_filter2_imagepos|ID=RunMat:filter2:InvalidInput|MSG=filter2: invalid input: filter2: unsupported input type char; expected numeric or logical values
A6_filter2_kernelpos|ID=RunMat:filter2:InvalidInput|MSG=filter2: invalid input: filter2: unsupported input type char; expected numeric or logical values
```

⇒ 「A5/A6 无区分力 ⇒ 必须各用各格、只能靠提交哪一件证据区分」不再是推论，而是**基线内两行完全相同、可直接复采比对的事实**。
⇒ 反例对照（有区分力，不可互代）：A7/A8 只在 `X data` / `Y data` 上分岔；A2 反向无前缀；A9 单前缀。
⇒ 使用后果：拿 A5 的输出充 A6、或反之，把这两行摆出来即判死。

## 状态

R1 只读不变；本 R2 自生成起只读；如需再修订另立 R3，不就地改数。

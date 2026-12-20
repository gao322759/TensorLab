# WIRING2-LOC-R2 —— 崩溃**根因**已定：TL 比较结果类型错（double 而非 logical），崩溃是次生症状

- 时刻：2026-12-11T05:39–05:46（本地），承接 `WIRING2-LOC-R1.md`（R1 不覆盖、不删改，本文件只追加）
- 触发：`numeric-core-lead` 05:39 给三条「判别式」；我按 R1 纪律**先写预测再跑**（`loc10.m` 头部注释即注册的 P-a…P-e）
- 边界不变：未改 `toolbox\`、`tests\`、`predict_int16_poisson.m`；未开 build 窗；未写 `gaps.md`
- **重要：本文件订正 R1 §4 的层归属。**

## §1 定论（一句话）

**TL 的关系/相等比较结果类型错**：`==` 与 `~=` **恒返回 `double`**（0/1），且 **1×1 标量基上的关系比较也返回 `double`**；该结果被下游当作**数值下标**，`0` 非法 ⇒ 抛 `RunMat:IndexOutOfBounds`。`true` 侧（值 1）恰好是合法下标、且结果值"碰巧相等"，所以看起来"有时正常"。

## §2 决定性证据：选择器的 `class()`

`loc9` 实测（`v=(1:9)'`，所有探针在 TL 内实跑）：

| 选择器表达式 | TL `class` | size | 选择结果 | `v(选择器)` |
|---|---|---|---|---|
| `v == 7`（1 true） | **double** | 9×1 | sum=1 | **ERR** |
| `v == 99`（0 true） | **double** | 9×1 | sum=0 | **ERR**（`loc10` D1） |
| `v ~= v`（0 true） | **double** | 9×1 | sum=0 | **ERR**（D4） |
| `v > 100`（0 true） | logical | 9×1 | sum=0 | OK（numel=0） |
| `v > 7 \| v < 3`（3 true） | logical | 9×1 | sum=4 | OK |
| `a \| false` | logical | 9×1 | sum=1 | OK |
| `~(~a)` | logical | 9×1 | sum=1 | OK |
| `logical(+a)` | logical | 9×1 | sum=1 | OK |
| `a(1:9)`（a 为 logical） | **double** | **1×9**（朝向翻转） | sum=1 | **ERR** |
| `reshape(a,9,1)` | **double**（丢 logical） | 9×1 | sum=1 | **ERR** |
| `find(a)` | double（应为 double） | 1×1 | 值 7 | OK |
| `[true false true]` 字面量 | logical | 1×3 | — | OK |

⇒ R1 §2 里「logical 字面量正常 / 比较表达式崩」的**真解释**：字面量与 `|`/`~`/`logical()` 产出 logical，而 `==`/`~=`/`a(...)`/`reshape` 产出 **double**。与"谁产出"无关，**只看最终是不是 logical**。

## §3 预注册预测 vs 实跑（`loc10.m` 头部先写，跑后填）

| 预测 | 内容 | 实测 |
|---|---|---|
| P-a | `v(v==99)`（`==` 0 true，double）⇒ **崩** | **ERR** ✅ |
| P-b | `v(v>99)`（`>` 0 true，logical）⇒ 正常空 | OK numel=0 ✅ |
| P-c | `v(v~=v)`：class 若 double 则崩 | class=**double**，**ERR** ✅ |
| P-d | 1×1 基 `x<3` 的 class | **double**（`loc10` D8）⇒ 与主因同源 ✅ |
| P-e | 1×1 `x==99` 的 class | double ✅（D9） |

补充实测：`v(v<0)`、`v(v<=0)`、`v(v>=100)` 在 9×1 基上全部 OK（`<`/`<=`/`>=` 返回 logical）；`x=7; x(x>100)` ⇒ **ERR**（1×1 基，index 0）。

## §4 由此订正 R1 的两处

1. **层归属订正（R1 §4）**：R1 写「TL 缺陷属 **L3 索引路径**」——**该表述不再成立**。主因在**比较运算符的结果类型**（比较产出 `double` 而非 logical，属 L2/L3 求值侧），索引只是**次生症状**：把一个"含 0 的数值下标"照数值规则处理，抛越界。R1 原文保留不删，以本条 `SUPERSEDED-BY: WIRING2-LOC-R2 §4.1`。
2. **R1 §2 的「与产生者无关、只与选中数一致」表述**：`loc8` 已证伪（`a|false`、`~(~a)`、`~(v~=1)` 都是恰 1 true 且**正常**）。真判据是 **class 是否 logical**。
3. 另订正 `numeric-core-lead` 05:39 判别式 1 的**混杂**：`v(+a)` / `v(a+0)` 也崩，但那两步已把 logical 显式转成 double，且 [0…1] 里确有下标 0 —— **MATLAB 同样会报错**（`v([0;0;…;1])` 抛下标非法），故它**不构成**"同一 bug"的证据；只有 `v(logical(+a))`（仍 logical）正常才说明问题在类型而非值。

## §5 顺带发现的相邻事实（单列，不并入本案，供立卡参考）

1. `v(true)`（标量 logical 选择器、基 9 元）TL 返回 **1 个元素**；MATLAB 返回全部 9 个 ⇒ 另一处语义错。
2. 对 logical 数组做下标 `a(1:9)`：TL 结果 **class=double 且 9×1 翻成 1×9**；`reshape(a,9,1)` 亦**丢失 logical** ⇒ "logical 类型不可穿透"族缺口。
3. `x(false)` / `x(true)`（字面量 logical 做下标）报 `RunMat:UnsupportedIndexType`（R1 已单列）。

## §6 对 8×8「未崩」的相容性（R1 遗留观测缺口）

现在可以解开：崩溃只需"某轮掩码最终是 **double** 且数值下标含 0"。predictor 的掩码是 `t(idx2) > g(idx2)`（`>`，9×1 基 ⇒ logical），**不是** `==`，故 3×3 崩溃点不能用本机制解释——见 §7 未决。

## §7 仍未决（不得当作已查清）

- **3×3 的真崩点与 §1 机制的关系未定**：`predict_int16_poisson` 的掩码来自 `>`（logical）。需一次「在同一脚本里打印 `class(t(idx2)>g(idx2))` 与 `class(idx2)` 每轮值」的跟踪——我**没有做**（时间盒内优先收口根因）。这一条明确留给 `TL-L3-LOGICAL-MASK-SINGLE-TRUE` 的承担者。
- `==` 为什么返回 double、是 builtin 层还是求值层：仅静态指向需读代码，未做。

## §8 七元

见同目录 `SEVEN-ELEMENTS-WIRING2-LOC2.txt`。R1 两个文件（`WIRING2-LOC-R1.md` 10,260 B / `28008C23…32882865`、`SEVEN-ELEMENTS-WIRING2-LOC.txt` 2,898 B / `6163F00F…B1D03B550`）**未被修改**。

# K89 定稿文本（R1，内联修订 rev2）— 供 platform-eng-lead 落 `docs/gaps.md`

- 出具：toolbox-lead，2026-12-11（rev1 06:24 → **rev2 06:33**：按 Leader 06:29 裁定改为**族 a / 族 b 分列**，并补 `loc24.m` 判别实验结论；**只有这一个文件，不存在第二份 K89 文本**）
- 状态：**Leader 06:29 已点头（前提两处已改），可直接落库**；`gaps.md` 由 platform 单一写者写入
- 依据：`docs\review\2026-12-11-imnoise-int16-poisson-truth\WIRING2-LOC-R5.md`（六格原串 + 判别实验 + 测量口径 + 边界）

---

## 一、可直接粘贴的 K89 正文

> **K89（观测）logical 基 `~=` 在 5 种操作数形态全报错；同基 `==` 在 4/5 形态正确、1×1 报错；两类失败分属同一缺陷的两个出口**
>
> 实测（冻结锚 `docs\review\2026-12-08-imag-juxt-truth\exe-frozen\tensorlab-DC88B52C.exe`，探针 `.tmp\wiring2\loc23.m` → 输出 `.tmp\wiring2\loc23.stdout.txt`，`--timeout-ms 25000`，`exit=0`，`[VM 8395.0 ms]`）：`EXPECT_N=6`（`~=` 5 形态 + `==` 的 1×1）、`ACTUAL_N=6`、**无第 7 格**。
>
> **族 a — `~=` 在 3 种非 1×1 形态（3 格）**：`9×1~=9×1`、`3×3~=3×3`、`9×1~=1×1`。identifier 被 Rust Debug 串污染，三格**逐字节相同**：`cannot convert LogicalArray(LogicalArray { data: [1, 0, 1, 0, 1, 0, 1, 0, 1], shape`（**83 B**，sha256 `6410190C81554F7719AFBE8A07B273F395988C9B9E2DEFC2757F46CEDF0B6DA0`）；同一条串的**后半段**落在 `e.message`：`[9, 1] }) to f64` / `[3, 3] }) to f64`（各 **16 B**）。**同一 identifier 对应两种不同操作数形态**（9×1 与 3×3），message 才区分形状。
>
> **订正（rev4，06:41，由 platform 06:39 现采核对发现）**：rev3 此处曾写「非 1×1 的 **4** 种形态（**4** 格）」，但只列 3 格 ⇒ 4+3=7≠6，**是错的**。错因：把 `1×1 ~= 9×1` 误算进族 a，而该格实测报 `RunMat:error`（12 B），属**族 b**。正确分配为 **族 a 3 格 + 族 b 3 格 = 6**，与 `EXPECT_N=6` 一致。原句保留于此，不删。
>
> **族 b — logical `1×1` 的二元比较（`==` 与 `~=` 均，3 格）**：`1×1~=9×1`、`1×1==1×1`、`1×1~=1×1`。identifier = `RunMat:error`（**12 B**，sha256 `D1DC9C8DFE0BBBFBC875CF84FC336D6AC1A7DA368EB3606F3E3FF7355DA3C1B1`）；message = `cannot convert Bool(true) to f64`（**32 B**，sha256 `C5127B3005E3B47CC596A5A7C6CB5148262B67EAA87852E6D7FED068A4C5D312`）。三格 message **逐字节相同** ⇒ `==` 与 `~=` 在 1×1 上**共用同一失败路径**（但两运算符的结论不合并：`==` 其余 4 形态正确，`~=` 其余形态见族 a）。
>
> **两族是同一缺陷的两个出口（Leader 06:29 裁定）**：文案里切得出 `: ` ⇒ 前半段当 identifier（族 a）；切不出 `: ` ⇒ 回落 `RunMat:error`（族 b 的 `cannot convert Bool(true) to f64` 全文无 `: `）。
>
> **切分规则（实测级，5 格样本）**：**缺省 id 派生路径**按 message 中**最后一个 `: `** 切分，identifier **保留其余全部 `: `**；分隔符 `: `（2 字节）在 id 与 msg 中**都不存在**；message 中无 `: ` 则回落 `RunMat:error`。样本计数（id 内保留 / 全文总数）：`Cell` **3/4**、`CharArray` **3/4**、`Cell(StructValue)` **5/6**（判别探针 `.tmp\wiring2\loc24.m` → `.tmp\wiring2\loc24.stdout.txt`，`exit=0`，`[VM 1103.0 ms]`）；`LogicalArray` 9 元素 **1/2**、20 元素 **1/2**（`.tmp\wiring2\loc23.m`）。三格原串——
> - `Cell`：`cannot convert Cell(CellArray { data: [Num(1.0), Num(2.0)], shape: [1, 2], rows: 1, cols`（**88 B**，内含 **3** 个 `: `）| `2 }) to f64`（11 B）
> - `CharArray`：`cannot convert CharArray(CharArray { data: ['a', 'b'], shape: [1, 2], rows: 1, cols`（**83 B**，内含 **3** 个 `: `）| `2 }) to f64`（11 B）
> - `Cell(StructValue)`：`cannot convert Cell(CellArray { data: [Struct(StructValue { fields: {"a": Num(1.0)} })], shape: [1, 1], rows: 1, cols`（**117 B**，内含 **5** 个 `: `）| `1 }) to f64`（11 B）
>
> ⇒ 三格 id 都**止于最后一个关键字 `cols` 之后、其 `: ` 之前**，保留除最后一个以外的全部 `: `。**「在 `shape: ` 处切」被证伪**（若真如此，id 应止于 `shape`，而 Cell 格会少 3 段）。
>
> **适用范围（与结论并列，缺此句会害下一个人改坏本来对的代码）**：该切分**只发生在"无显式 identifier"的错误族**。有显式 id 者（如 `RunMat:UndefinedVariable`，message `Undefined variable: S`）**不经过该派生路径**，message 里的 `: ` **原样保留、未被切**。证据：同探针 K1–K3（`S.a = 1` / `N.a.b = 1` / `A(1).a = 1`）的 id 为 `RunMat:UndefinedVariable`（24 B，sha `3D401724…A524E7`）、message 完整（21 B）。⇒ 修这条缺陷时**不要顺手改所有错误文案**。
>
> **可见后果**：①同一 identifier 覆盖多种操作数形态；②同一缺陷换 `data` 内容后 id 改变（9 元素 83 B / 矩阵外对照 20 元素 116 B，sha `6410190C…` → `7BD1FC4C…`）。⇒ 用户写 `catch e; strcmp(e.identifier,'…')` **对同一缺陷抓不住**，可捕获性随数据变化。
>
> **长度口径**：ASCII 字节数，且字节数 == 字符数（涉串每字节 < 0x80）；不含探针前缀标签。**完整原串不可由两字段补全**（缺 `: ` 2 字节），只给下界：9 元素 ≥101 B、20 元素 ≥135 B，**不写「总长 = X」**。
>
> **矩阵外声明**：`logical 20×1~=20×1` 属矩阵外对照格（144 格矩阵的 5 种形态不含 20×1），**不计入 6 格、不计 EXPECT_N、不构成第 7 格**。
>
> **与既有条目关系**：与 K86 交叉引用、**不合并**（K86 是「不报错但类型错」，本条是「直接报错」）。**串泄漏**属既有 `TL-L5-DEBUG-STRING-LEAK` / `TL-L5-DEBUG-LEAK-SIBLINGS`，只交叉引用、**不改判**。**字段错位（id/msg 劈分）**已由 Leader 单独立卡 `TL-L5-ERRID-MSG-SPLIT`（runtime，只读）；本条「id 随数据变化、`strcmp` 抓不住」是该卡的**可见后果**，**不另立卡**。
>
> **归属**：哪个文件哪一行派生 identifier、为何漏 2 字节——**待 `TL-L5-ERRID-MSG-SPLIT` 定位到文件+行后由 Leader 裁定**，本条不下层归属。
>
> **订正留痕**：报告者先在 `WIRING2-LOC-R4.md` §3 记「2 处 Rust Debug 串」，实为 **3 格**（同一 id 串在三种形态复现）；R4 已按 R8 保留原句 + 追加订正行。Leader 06:20 的「按首个 `: ` 切」推断被同一格数据证伪（`{ data: [` 处即有 `: `），已在 `WIRING2-LOC-R5.md` §3.3 原样记录，不放宽。

---

## 二、与 platform 现有 K89 正文的差异清单（逐处）

| 处 | 现文 | 应改为 | 理由 |
|---|---|---|---|
| 标题 | 「同基 `==` 正确」 | 「`==` 在 4/5 形态正确、1×1 报错」 | 1×1 的 `==` 实测报 `RunMat:error` |
| 结构 | 单族 + Debug 2 / 笼统 1 / 待补 3 | **族 a（Debug+错位）/ 族 b（`cannot convert Bool(true) to f64`）** | Leader 06:29 裁定 |
| 分类计数 | Debug 2 处 / 笼统 1 处 / 待补 3 处 | Debug **3 格** / `RunMat:error` **3 格** / 待补 **0** | #1/#2/#3 同串；#4/#5/#6 同串 |
| 截断 | 「截断前缀照抄」 | 「id = message 在**最后一个 `: `** 之前；缺口恒 2 B」 | `loc24` 判别实验（4–6 个 `: ` 的三格） |
| 总长 | （未写） | 「不写总长；下界 ≥101 B / ≥135 B」 | 两字段不可补全 |
| 1×1 vs 1×1 归属 | 待补 id 类 | 族 b | 实测 12 B 标识 |
| 1×1 vs n×1 归属 | 笼统 `RunMat:error` 类 | **族 b（不变）** | — |

## 三、我没有替你判的两件事（已被 Leader 06:29 裁定，此处仅备忘）

1. 是否把两族当**同一缺陷的两种表现** → **裁定：算一条缺陷、两个出口**。
2. 「id 随数据变、`strcmp` 抓不住」是否另立卡 → **裁定：不另立**，作 `TL-L5-ERRID-MSG-SPLIT` 的可见后果。

## 四、证据件

- `docs\review\2026-12-11-imnoise-int16-poisson-truth\WIRING2-LOC-R5.md`
- `docs\review\2026-12-11-imnoise-int16-poisson-truth\SEVEN-ELEMENTS-WIRING2-LOC5.txt`
- `.tmp\wiring2\loc23.m` / `.tmp\wiring2\loc23.stdout.txt`（6 格）
- `.tmp\wiring2\loc24.m` / `.tmp\wiring2\loc24.prediction.txt` / `.tmp\wiring2\loc24.stdout.txt`（判别实验）

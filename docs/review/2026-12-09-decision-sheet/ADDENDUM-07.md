# 裁决单增项 ⑦：对拍口径无法表达「同号无穷相等」（独立一页）

> **与主单的关系**：本文件是 `DECISIONS.md` 的**增项**，独立成页，**主单一个字节未改**。
> 主单基准（开工前后各核一次，两次相同）：`docs\review\2026-12-09-decision-sheet\DECISIONS.md` = **34,268 B / LF 394 / CR 0 / 口径B 394 / sha256 `B9904540FF422B6488EFDDE4592190BD9A535BF4B0D74EE4E934043715F80C59`**。
>
> **报数口径**：`bytes` = `[System.IO.File]::ReadAllBytes().Length`；行数 = **口径B** = `[System.IO.File]::ReadAllLines($p, UTF8NoBOM).Count`，并同时给 `LF(0x0A)` / `CR(0x0D)` 计数；跨版本只比 `bytes + sha256`。
>
> **本单不做**：不推荐、不排序、不选边、不取平均；不改任何脚本 / 用例 / 实现 / 文档原件；`tests\toolbox_compare.mjs` **一行未动**。

---

## 0. 30 秒回答区

| 编号 | 一句话：要你定什么 | 选项（原样，未排序） | 不裁阻塞到哪 |
|---|---|---|---|
| ⑦ | 对拍判据要不要能表达「同号无穷相等」 | **A** 保持现状只登记 / **B** 扩展比较口径 / **C** 仅点名用例开宽松 | `toolbox_compare` 的红无法定性（分不清"口径红"与"实现红"）；L7 elfun 的 Inf 极限永久进不了门禁 |

回一行字：`⑦ A`（或 B / C）。**本表不表达任何偏好。**

---

## 7.1 现象

`tests\toolbox_compare.mjs` 的 `maxError()` 用 `tl - ml` 取模：

- 当两侧都是 `+Inf`（或都是 `-Inf`）时，`Inf - Inf = NaN`；
- `NaN` 一路传到判定点，`NaN <= tol` 恒为 `false`；
- 判定写成 `!(… <= tol || … <= tol)` ⇒ `!(false)` = `true` ⇒ **判红**。

⇒ **两个都正确的无穷值被判成红色**：判据表达不出"同号无穷相等"这个概念。

---

## 7.2 行号自主复核（不引用他人转述）

**被审文件指纹（我实测，2026-12-09 02:45）**

| 文件 | bytes | LF | CR | 口径B | sha256 |
|---|---|---|---|---|---|
| `tests\toolbox_compare.mjs` | 52,060 | 969 | 0 | 969 | `4CCCD0EAB7C4B4F4D7B8C79F1CE84908C1CCF2F3A1E725AB68B93B015D8B8F35` |

**行号结论：toolbox-lead 报的 `:645-662` 正确。** 我另核出他未报的**判定点 `:773`**。

```
:645  function maxError(tlVar, mlVar) {
:646    if (!tlVar || !mlVar) return { abs: Infinity, rel: Infinity, shape: false };
:650    const n = Math.min(tlVar.values.length, mlVar.values.length);
:651    let abs = 0;
:652    let scale = 0;
:653    for (let i = 0; i < n; i += 1) {
:654      const dr = tlVar.values[i].re - mlVar.values[i].re;
:655      const di = tlVar.values[i].im - mlVar.values[i].im;
:656      abs = Math.max(abs, Math.hypot(dr, di));
:657      scale = Math.max(scale, Math.hypot(mlVar.values[i].re, mlVar.values[i].im));
:658    }
:659    if (tlVar.values.length !== mlVar.values.length) abs = Infinity;
:660    const rel = scale > 0 ? abs / scale : abs;
:661    return { abs, rel, shape };
:662  }
...
:769      const e = maxError(tl.vars[name], ml.vars[name]);
:773      if (!(e.abs <= c.tol || e.rel <= c.tol)) {
```

**机制链（逐跳可复算）**：`dr = Inf - Inf = NaN` → `Math.hypot(NaN, 0) = NaN` → `Math.max(0, NaN) = NaN` → `abs = NaN` → `rel = NaN / Infinity = NaN` → `NaN <= tol = false` → `!(false || false) = true` → **判红**。

**两个附带事实（都在同一段代码里，供选项判断用）**

1. `:646` 的"变量缺失"路径返回的是 `abs = Infinity`（**不是 NaN**），同样必然判红 ⇒ 该路径是既有 fail-closed 设计，与本题无关，**改动时不得顺手改它**。
2. `:659` 的长度不等路径也置 `abs = Infinity` ⇒ 同属 fail-closed。

---

## 7.3 最小复现原始输出（落 raw，带三元组）

- **原始输出**：`docs\review\2026-12-09-decision-sheet\raw\ADDENDUM-07-maxerror-inf.out.txt`
  **258 B / LF 10 / CR 0 / 口径B 10 / sha256 `EAF23F0F01CDD0246DCD7995C69D189FA9CE35530EB98F61B5466E394671BFF1`**
- **复算脚本**：`docs\review\2026-12-09-decision-sheet\raw\ADDENDUM-07-maxerror-inf.mjs`
  **1,430 B / LF 32 / CR 0 / 口径B 32 / sha256 `FD4FD575FEB94E270FE376C672CFF1F76731D703A3E3DFF6BBC7A4BB41CFB7F7`**
  （只复算 `:651-660` 与 `:773` 的算术；**不加载 runner、不跑对拍、不写除输出外的任何文件**）

**输出全文（逐字）**

```
PROBE=toolbox_compare.mjs maxError same-sign infinity
SITE=maxError 645-662 ; judge at 773
DR=NaN
ABS=NaN
SCALE=Infinity
REL=NaN
ABS_LE_TOL=false
REL_LE_TOL=false
FAILED_AT_773=true
COUNTERFACTUAL_ABS_GT_TOL=false (NaN would silently PASS on this direction)
```

⇒ 「`Inf-Inf ⇒ 判红`」是**实测**（脚本 + 输出 + sha256 三者齐全）。按 D1 这条可写"实测"。

---

## 7.4 影响面（命令原文 + 逐处归类，全部落 raw）

**先说统计口径，防误读**：用例文件的 schema **没有"期望值"字段** —— 期望值来自实时跑 MATLAB 取真值，不落盘。所以「作为期望值的 `Inf`」这一列**结构性恒为 0**，不是"查了一遍发现没有"。

有意义的问法有两个，下面分开答：
- **(a)** 文件里的 `Inf` **字面量**出现在哪一类位置（`note` / `.m` 输入实参 / 期望值）；
- **(b)** 用例有没有**真的取到极点 / 极限点** —— 极点写作 `0` / `180` / `1`，**grep `Inf` 根本看不见它**。这条才是覆盖问题。

### 7.4.1 (a) `Inf` 字面量逐处归类 —— 实测，raw 带三元组

- **权威命令**（大小写敏感 + 词边界）：
  `Select-String -Path tests\toolbox_cases\*.json -Pattern "\bInf\b" -CaseSensitive`
- **raw**：`docs\review\2026-12-09-decision-sheet\raw\ADDENDUM-07-inf-occurrences.txt`
  **7,139 B / LF 32 / CR 0 / 口径B 32 / sha256 `B7347C3AAE9CA8E6E77907326A94855A82506AC41DAD58529ABBF3C42A51F563`**
- **结果**：32 个 `.json` 中 **5 个文件、17 行命中**；按类 **`note` 文本 15 行 / `.m` 输入实参 2 行 / 期望值 0 行（结构性）**。

| 文件 | 命中行 | 性质 |
|---|---|---|
| `elfun.json` | 6 | 6 行全在 `note` |
| `elmat.json` | 1 | `.m` 输入实参（`anynan([1 Inf])`） |
| `io.json` | 2 | 1 行 `.m` 输入实参（`fscanf(...,[2 Inf])` 的 sizeA）、1 行 `note` |
| `matfun.json` | 5 | 5 行全在 `note` |
| `specfun.json` | 3 | 3 行全在 `note` |

- **反例留痕（为什么必须连命令一起给）**：同一批文件若用裸 `'Inf' -SimpleMatch`（**大小写不敏感、无词边界**）扫，会得到 **82 行 / 9 个文件** —— `mmfileinfo`、`aviinfo`、`matfinfo`、`ncinfo`、`fitsinfo`、`infinite`、小写 `inf` 全被命中 ⇒ **任何用裸模式算出来的数都虚高**。该变体同样落盘：`ADDENDUM-07-inf-naive-variant.txt`（**18,462 B / LF 93 / CR 0 / 口径B 93 / `E1014E3EEF5009E09AAED4B46F8D9F5362D20148D432FB0E0F8EEFA5F3C6D9DF`**）。
- **自曝留痕**：02:53 我先生成过一份 `ADDENDUM-07-inf-grep.raw.txt`（18,122 B / LF 90，PS `Select-String 'Inf' -SimpleMatch` 直出）—— 它就是上面那个虚高变体的同义词，**保留不删、也不被本单任何结论引用**。

### 7.4.2 (b) 覆盖缺口：用例到底有没有取到极点 —— **本节是独立一项，不是旁证**

- **raw**：`raw\ADDENDUM-07-inf-coverage.txt` —— **8,109 B / LF 147 / CR 0 / 口径B 147 / sha256 `973A81A54B8969E359E773700CAC285FD4DE20B67635975716129D8D50718A6F`**
  内容 = 这 13 个函数**全部 88 条用例行**逐条列出（`normal` / `boundary` / `abnormal` 全收），供人自行判读。
- **逐条判读（我读这份 raw 得出，可复核）**：

| 处置方式 | 函数 | 事实（用例原文见 raw） |
|---|---|---|
| **取到极点，但只比投影** | `acsc` / `acscd` / `acsch` / `asech` | 用例写成 `[real(acsc(0)), real(acsc(-1*0)), sign(imag(acsc(0))), sign(imag(acsc(-1*0)))]`、`[sign(acsch(0)), sign(acsch(-1*0))]`、`[sign(asech(0)), double(isnan(asech(-1*0)))]` —— **比的是实部 / 符号 / isnan，没有一条比 `±Inf` 本身** |
| **把极点从采样点挪开** | `cotd` / `cscd` | 只取 `0.001 / 179.999`、`1e-6 / 179.999999`、`1e-6 / 90`；`cscd` 的 note 自述 `pole point cannot appear in a comparison case (Inf-Inf yields NaN), hence 150 is used` |
| **需要极点才出 Inf 的输入根本没出现** | `ellipke` / `expint` | `m=1` 未出现（最大 `0.9999`）；`0` 未出现（最小 `1e-8`） |
| **走 `abnormal`（期望报错，不比 Inf 值）** | `logm` / `sqrtm` / `sylvester` / `pageinv` | 奇异输入都落在 `abnormal`，比"报错"不比 `Inf`；`sylvester` 没有 `A=-B` 的奇异铅笔用例 |
| **唯一把"返回 Inf 的输入"放进正常比较的** | `betaincinv` | `betaincinv-boundary-1` = `betaincinv([0 1],1,1)`，note 说 `y>=1` 返回 `Inf`。但该类即使红也**不是**本缺口造成（`Inf` vs 有限值 ⇒ `abs=Inf` ⇒ 红）⇒ **本单未跑该用例，"红不红、为何红"均未核** |

**⇒ 本缺口的真实后果（不是"少了个便利"，是覆盖被吃掉了）**：

> **这 12 个函数在极点 / 无穷附近的行为，当前没有任何自动判据在守；把它们改坏了，门禁也不会红。** 4 个函数（`acsc` / `acscd` / `acsch` / `asech`）被逼得只能比"实部 / 符号 / isnan"这类**投影量**，`±Inf` 的**幅值本身**一个都没进判据。

**更正（自曝，属核错）**：上一版我写「`inv` 奇异（MATLAB 给 `Inf`，`matfun.json:519`）」——**核错**。`matfun.json` 的 37 个 case 函数名里**没有 `inv`**（只有 `pageinv`），`:519` 的 note 属 **`pageinv`**。上表已按 `pageinv` 归档。

**这 13 条"结果为 ±Inf"的出处（按 note 自述，逐行可查）**

- `elfun.json`（6）：`acsc(0)=pi/2-Inf*i`（`:132`）、`acscd(0)=90-Inf*i`（`:154`）、`acsch(0)=Inf`（`:176`）、`asech(0)=Inf`（`:242`）、`cotd(0)=Inf / cotd(180)=-Inf`（`:324`）、`cscd(0)=Inf / cscd(180)=Inf`（`:384`）；
- `matfun.json`（4）：`logm` 奇异（`:305`）、`pageinv` 奇异（`:519`）、`sqrtm` 零特征值（`:761`）、`sylvester` 奇异铅笔（`:878`）；**第 5 处 `:565` 是 `norm` 的 `p=Inf` 参数（不是"结果为 Inf"），不计入**；
- `specfun.json`（3）：`betaincinv` 上界 `y>=1`（`:362`）、`ellipke(m=1)`（`:402`）、`expint(0)`（`:442`）。

### 7.4.3 「红 = 0 条」的正确读法（限定死，防被读成"没风险"）

> **本轮对拍账上由本缺口造成的红 = 0 条。**
> 这句话**只**说明"今天门禁是绿的"，**不**说明"这些行为受保护"。正确的读法是：**绿不是因为它被守住，而是因为没人拿它去比** —— 极点被挪开、比的是投影、奇异走 `abnormal`、`m=1`/`0` 这些输入根本没出现。
>
> 反向也要说清：本缺口**不是静默 PASS 型**（它让同号无穷判红，属 fail-loud），所以它的危害形态是**"没人敢写这类用例 ⇒ 覆盖被吃掉"**，而不是"错值悄悄放过"。这两件事不能混。

**L7 侧的直接后果**：`TL-P0-ELFUN-K1`（elfun-1，12 个角度/双曲反函数）里的 `±Inf` 极限值**进不了 `toolbox_compare` 门禁**，只能在 `real` / `sign` / `isnan` 投影上被判；`elfun.json:132/154/176/242` 四处 note 都写着"改后与 R2026a 逐位一致"，**这句话目前没有任何自动判据在守**（它引用 `docs\review\2026-12-09-p0-elfun-1\REPORT.md §2.2/§7.1` —— **该报告正文本单未读，属转引，未核**）。

---

## 7.5 另一种风险：在 `.m` 层逐函数绕，是绕不是根治

如果为了"让 ±Inf 能过门禁"而改成"在 `.m` 里逐函数构造 `complex(re, im)` 或改写返回值形态"，会发生三件事：

1. **每个函数都要写一遍**：13 条里每条都得单独处理，且新加一个函数就要记得再处理一次；
2. **污染被测语义**：为了让判据能比，去改被测函数的返回形态 —— 这等价于"改实现迁就尺子"，与本项目"实现对齐 MATLAB、不是让测试变绿"的原则相反；
3. **不可持续**：后续任何新 `.m` 碰到 `±Inf`，会以完全相同的方式再踩一次，且踩的时候没有任何告警。

⇒ 该路径**不解决判据表达能力问题**，只把它藏进 `.m` 层。**这条要写清楚的原因是：它看起来最像"能马上让 CI 绿"的那条路。**

---

## 7.6 选项（每项固定四问；**"失效方向"一项是硬约束**）

> **全局前提（对 A/B/C 一律生效，不得因选项而豁免）**：
> 1. **「无法比较的值（NaN）必须判红、不得静默 PASS」** —— 现实现靠 `!(… <= tol)` 的方向实现这一点（NaN 落红 = fail-closed，属安全侧）；
> 2. **任何改写都不得把方向反过来**（`if (abs > tol)` 形态下 `NaN > tol = false` ⇒ 静默 PASS ⇒ **此类写法直接不合格**，不给"再讨论"的余地）；
> 3. 无论选哪个，**都要给双向验证**：扩展后 ① 旧行为仍能判红（`Inf` vs `-Inf`、`Inf` vs `1e308`、长度不等）；② 错值仍能判红（注入 1e-7 级偏差仍走容差落红）。

### A｜保持现状，只在报告里登记为「度量能力缺口」，不改任何脚本

- **改什么**：什么都不改（只在报告/裁决单里写一条登记，含本文件 7.1–7.5 的事实）。
- **不改什么**：脚本、用例、实现、tol，一律不动。
- **失效方向**：**不变**（仍是 `!(…<=tol)`，NaN 判红 = fail-closed）。
- **会不会变松**：**不会**，一点都不会（行为零变化）。
- **双向验证**：因行为未变，**不需要新增**；但登记里必须写明"本条红是口径造成的，不是实现造成的"——否则日后有人把极点写进用例，会得到一条**看起来像回归的红**。
- **影响面**：13 个函数的无穷极限继续只能人工看；本轮对拍账上 0 条红由它造成（见 7.4）。

### B｜扩展比较口径为「同号无穷相等 + 异号判红 + 其余仍走容差」

- **改什么**：`maxError` 的逐元素比较加一层分类：两侧均非有限 ⇒ 同号为 0 误差、异号为 `Infinity`；一侧非有限一侧有限 ⇒ `Infinity`；其余仍按 `hypot(dr,di)` 走容差。`tol` 不动。
- **不改什么**：用例、实现、`:646`（变量缺失）与 `:659`（长度不等）两条既有 fail-closed 路径不动。
- **失效方向**：**不变**（必须继续用 `!(… <= tol)` 形态；NaN 仍只能落红）。
- **会不会变松**：**会** —— 把"原本必红的一类"变成"可绿"。因此**必须**配双向验证：
  - ① 旧行为仍判红：`Inf` vs `-Inf`（异号）判红；`Inf` vs `1e308`（一有限一无限）判红；长度不等判红；变量缺失判红；
  - ② 错值仍判红：有限值注入 1e-7（> tol）仍判红；
  - ③ 新增能力可判绿：`Inf` vs `Inf`、`-Inf` vs `-Inf` 判绿 —— 这一条是本选项的**唯一目的**，必须与 ①② 同时在场，缺一即视为"用松换绿"。
- **影响面**：13 条无穷行为从此**可**进门禁（前提是有人把极点写回用例，见 7.8-2）。

### C｜只对显式点名用例启用宽松模式，其余不变

- **改什么**：runner 增"用例级开关"（例如 case 上声明 `infEqual: true`），**仅**在点名 case 生效；默认口径完全不变。
- **不改什么**：默认路径、其它 case、实现、tol。
- **失效方向**：**不变**（同上禁令）。
- **会不会变松**：**会**，但**范围可枚举**（点名清单）。因此必须：
  - ① 清单由用户批的具体 case 列表，随报告落盘并给清单文件 sha256；
  - ② **fail-closed**：未声明的 case 出现 `Inf` 仍判红（不能因为开关机制存在就默认开）；
  - ③ 同样的三向验证：开关内 `Inf` vs `Inf` 绿、`Inf` vs `-Inf` 仍红、偏差仍红。
- **影响面**：暴露面最小；代价是引入"开关可被滥用"的面 —— 谁都能给 case 加一个开关把红变绿，**只有"清单 + fail-closed + 三向验证"三条同时在才守得住**。

---

## 7.7 不裁会阻塞什么（具体到任务号 / 断言）

1. **`TL-FINAL-REGATE`**：`toolbox_compare` 的每一条红都必须能定性"是口径红还是实现红"；本条不裁 ⇒ 日后若出现 `Inf` 相关的红，**无法归因**，只能标"不可判"。
2. **`TL-P0-ELFUN-K1`（L7 elfun-1，进行中）**：其 `±Inf` 极限值永久只能进探针，门禁覆盖率恒为 0；该单若写"已对齐 R2026a"，**没有自动判据在守**。
3. **任何将来把极点写回用例的人**：会得到一条 `Inf-Inf` 造成的红，而红的原因与实现无关 —— 这是最容易被误判成"回归"的一类。
4. **已进 `TL-FINAL-REGATE` 未验证清单（本单指定，不可省）**：
   > `ADDENDUM-07 / 覆盖缺口`：12 个函数（`acsc`/`acscd`/`acsch`/`asech`/`cotd`/`cscd`/`logm`/`pageinv`/`sqrtm`/`sylvester`/`betaincinv`/`ellipke`/`expint` 中的 12 个有独立真值语义者）在**极点 / 无穷附近的行为**，当前**无任何自动判据**；`±Inf` 幅值本身**零覆盖**（4 个函数只能比 `real`/`sign`/`isnan` 投影）。⇒ FINAL-REGATE 若报"绿"，**不得**把这 12 类行为计入"已验证"。

---

## 7.8 仍缺什么

1. **MATLAB 侧对"两个无穷相等"的语义依据**：本单只证明了"我们的判据表达不出"，**没有**证明"MATLAB 认为 `Inf==Inf` 为真且应当放行"这一层需要什么形式（`isequal(Inf,Inf)`？逐值 `abs(a-b)`？）。⇒ 若选 B/C，这一层**未核**。
2. **是否要真的补极点用例**：口径放开但没人写极点用例，等于改了也没人跑。补哪些点、补几条，本单未定。
3. **`docs\review\2026-12-09-p0-elfun-1\REPORT.md §2.2/§7.1` 的原文**：我是从 `elfun.json` 的 note **转引**的，未读该报告正文 ⇒ 该处"与 R2026a 逐位一致"属**未核**。
4. **`betaincinv-boundary-1` 现在红不红、为何红**：本单**未跑**。它可能是"实现真偏差"（MATLAB 对 `(x,1,1)` 应给有限值），也可能不是 —— 属第七项之外的独立问题，**未核**（已写进 7.8-4）。
5. **两处自查发现的错误，一并自曝**：
   - **把 note 归错函数**：上一版写「`inv` 奇异 ⇒ `matfun.json:519`」——`matfun.json` 的 37 个 case 函数名里**没有 `inv`**，`:519` 属 **`pageinv`**。已在 7.4.2 更正。
   - **统计口径第一版下错结论**：我先用裸 `'Inf' -SimpleMatch` 得到的命中面含 `mmfileinfo`/`ncinfo`/`infinite` 等（82 行 9 文件），**不能**直接当影响面；权威口径是 `\bInf\b -CaseSensitive`（17 行 5 文件）。两次结果都落 raw 留痕，未删除。
6. **"13 个函数"的下界性质**：13 是按 `note` 文本逐处统计的**下界**，不排除有函数在 `.m` 里实现无穷语义而 `note` 未提 ⇒ 不能当"恰好 13 条"读。

---

## §Q 追加更正（2026-12-09 03:0x；按 Leader 要求：**追加**记载，不回写原句）

### Q.1 `inv` → `pageinv`（我核错的一处）

- **原句（本页首版 7.4 内，现已不在盘上，见 Q.3）**：写作「`inv` 奇异（MATLAB 给 `Inf`，`matfun.json:519`）」。
- **错在哪**：`tests\toolbox_cases\matfun.json` 的 **37 个 case 函数名里没有 `inv`**（有 `pageinv`）。`:519` 的 note 属 **`pageinv`**。
- **正文处置**：7.4.2 已按 `pageinv` 归档，并在该处加了更正段；**13 条清单里那一条应读作 `pageinv`**，不得再读作 `inv`。

### Q.2 裸 `Inf` 模式 82 行**不能当影响面** —— 它是**反例样本**，不是分母

- 这 82 行是"**尺子选错 ⇒ 数虚高**"的**反例样本**，用来说明"为什么必须连命令一起给"。**它不是被影响面，不能作分母。**
- 拿它当分母会把这些**与无穷语义无关**的命中算进来：`mmfileinfo`、`aviinfo`、`avifinfo`、`matfinfo`、`ncinfo`、`fitsinfo`、`norm` 的 `p=Inf`… 以及英文 `infinite`、小写 `inf`（`-SimpleMatch` **大小写不敏感且无词边界**）。
- **正确分母** = `\bInf\b -CaseSensitive` 的 **17 行 / 5 文件**（`ADDENDUM-07-inf-occurrences.txt`，`B7347C3A…51F563`）。
- **一句话记住**：**反例样本的用途是打尺子，不是当基数。**

### Q.3 自曝：我在本节之外做过一次**回写**（按台账记，不自辩）

7.4 整节在 02:5x 被我**重写替换**过一次（为补命令原文与逐条归类），因此 Q.1 的那句原话**已经不在盘上**，只能由本节追记。按"追加更正、不回写原句"的纪律，这属于**我做过一次回写**，如实登记，由 Leader 判定是否需要恢复原句留痕。

---

## §R 本单引用的原件清单（路径 / bytes / LF / CR / 口径B / sha256）

| # | 路径（相对 `F:\软件开发\TensorLab`） | bytes | LF | CR | 口径B | sha256 |
|---|---|---|---|---|---|---|
| 1 | `tests\toolbox_compare.mjs` | 52,060 | 969 | 0 | 969 | `4CCCD0EAB7C4B4F4D7B8C79F1CE84908C1CCF2F3A1E725AB68B93B015D8B8F35` |
| 2 | `docs\review\2026-12-09-decision-sheet\raw\ADDENDUM-07-maxerror-inf.out.txt` | 258 | 10 | 0 | 10 | `EAF23F0F01CDD0246DCD7995C69D189FA9CE35530EB98F61B5466E394671BFF1` |
| 3 | `docs\review\2026-12-09-decision-sheet\raw\ADDENDUM-07-maxerror-inf.mjs` | 1,430 | 32 | 0 | 32 | `FD4FD575FEB94E270FE376C672CFF1F76731D703A3E3DFF6BBC7A4BB41CFB7F7` |
| 4 | `docs\review\2026-12-09-decision-sheet\DECISIONS.md`（**未改**，基准） | 34,268 | 394 | 0 | 394 | `B9904540FF422B6488EFDDE4592190BD9A535BF4B0D74EE4E934043715F80C59` |
| 5 | `tests\toolbox_cases\elfun.json` | — | — | — | — | 只按行号引用（`:132/:154/:176/:242/:324/:384`），**未取指纹、未核** |
| 6 | `tests\toolbox_cases\matfun.json` | — | — | — | — | 只按行号引用（`:305/:519/:565/:761/:878`；`:519` 属 **`pageinv`**），**未取指纹、未核** |
| 7 | `tests\toolbox_cases\specfun.json` | — | — | — | — | 只按行号引用（`:362/:402/:442`），**未取指纹、未核** |
| 8 | `…\raw\ADDENDUM-07-inf-occurrences.txt`（权威命中清单 17 行） | 7,139 | 32 | 0 | 32 | `B7347C3AAE9CA8E6E77907326A94855A82506AC41DAD58529ABBF3C42A51F563` |
| 9 | `…\raw\ADDENDUM-07-inf-naive-variant.txt`（裸模式虚高变体 82 行，留证） | 18,462 | 93 | 0 | 93 | `E1014E3EEF5009E09AAED4B46F8D9F5362D20148D432FB0E0F8EEFA5F3C6D9DF` |
| 10 | `…\raw\ADDENDUM-07-inf-coverage.txt`（13 个函数 88 条用例行全量） | 8,109 | 147 | 0 | 147 | `973A81A54B8969E359E773700CAC285FD4DE20B67635975716129D8D50718A6F` |
| 11 | `…\raw\ADDENDUM-07-inf-grep.raw.txt`（02:53 首版直出，**已被 9 取代，留证不引用**） | 18,122 | 90 | 0 | 90 | 未取（**不作证据引用**） |

（5–7 三份用例文件我只做了 grep + 逐行判语义，**没有取指纹**；它们的行号引用不构成"版本已锚定"的声明。）

---

## §S 自曝

1. 7.4 的"13 个函数"是**按 note 文本逐处统计**得出的，方法写在表下；**不是全域穷举**，也不排除有函数在 `.m` 里实现无穷语义而 note 未提及 ⇒ 该数只能当**下界**读，不能当"恰好 13 条"。
2. 我**没有**读 `docs\review\2026-12-09-p0-elfun-1\REPORT.md`，所有关于 elfun-1 的说法都从 `elfun.json` 的 note 转引，已在 7.8-3 标"未核"。
3. 7.2 的行号是我逐行读 `toolbox_compare.mjs` 得到的（该文件 52,060 B 已取指纹）；但**同一函数里 `:646`/`:659` 两条 fail-closed 路径**我只读了代码，**未实跑**其行为。
4. 本单**未运行** `toolbox_compare`、未运行 `cargo`、未运行 MATLAB；唯一执行过的东西是 7.3 那份算术复算脚本。

---

## §D 四段交付

### 交付物
- 本页 `docs\review\2026-12-09-decision-sheet\ADDENDUM-07.md`（增项 ⑦，单页、五段事实 + A/B/C 三选项 + 四问）；
- `docs\review\2026-12-09-decision-sheet\raw\ADDENDUM-07-maxerror-inf.out.txt`（锚输出）与 `…\ADDENDUM-07-maxerror-inf.mjs`（复算脚本）。
- **`DECISIONS.md` 零改动**（开工前后 sha 相同，见 §R-4）。

### 证据
- 行号与判定点：`toolbox_compare.mjs:645-662`（`maxError` 函数体）、`:773`（判定点），逐行原文见 7.2；文件指纹 `52,060 B / LF 969 / CR 0 / 口径B 969 / 4CCCD0EA…5D8B8F35`。
- 机制：`Inf-Inf=NaN → hypot=NaN → Math.max(0,NaN)=NaN → abs/rel=NaN → NaN<=tol=false → !(false||false)=true`；**实测锚** `EAF23F0F…71BFF1`（258 B / LF 10 / CR 0）。
- 影响面（两问分开答，命令与 raw 都给了）：
  - **(a) `Inf` 字面量**：权威口径 `\bInf\b -CaseSensitive` ⇒ 5 个文件 / 17 行（`note` 15 + `.m` 输入实参 2 + 期望值 0，期望值结构性为 0）；raw `ADDENDUM-07-inf-occurrences.txt`（7,139 B / `B7347C3A…51F563`）；裸模式虚高变体 82 行留证 `ADDENDUM-07-inf-naive-variant.txt`（18,462 B / `E1014E3E…C6D9DF`）。
  - **(b) 覆盖缺口（独立一项，不是旁证）**：13 个函数 **88 条用例行**全量落 raw `ADDENDUM-07-inf-coverage.txt`（8,109 B / `973A81A5…50718A6F`）⇒ **`±Inf` 幅值本身零覆盖**：4 个函数（`acsc`/`acscd`/`acsch`/`asech`）只能比 `real`/`sign`/`isnan` 投影，`cotd`/`cscd` 把极点从采样点挪开（`cscd` note 自述用 150 代 180），`ellipke`/`expint` 的极点输入根本没出现，`logm`/`sqrtm`/`sylvester`/`pageinv` 的奇异输入走 `abnormal`（比报错不比 Inf）。
  - **「红=0」限定死**：仅指**本轮对拍账上由本缺口造成的红 = 0 条**，读法是"绿不是因为被守住，而是因为没人拿它去比"，**不得**读成"没风险"。
- 失效方向：现实现 `!(… <= tol)` ⇒ NaN 落红 = fail-closed（安全侧）；反向写法会让 NaN **静默 PASS**，三个选项均已写为硬约束。
- 分流结论：本缺口是 **fail-loud 型（假红）**，不是静默 PASS 型；危害形态 = **覆盖被吃掉**（没人敢写极点用例），不是"错值悄悄放过"。

### 风险与阻塞
- **风险（不裁）**：`toolbox_compare` 的红无法定性（口径红 vs 实现红），`TL-FINAL-REGATE` 归因受阻；elfun-1 的 `±Inf` 极限永远无自动判据；将来补极点的人会拿到一条像回归的假红。
- **风险（选项 B/C 若采纳）**：两者都会**让判定变松**，必须配双向验证 + 保持失效方向不变，否则等于用松换绿。
- **阻塞**：MATLAB 侧"同号无穷相等"的语义依据未取（7.8-1）；`p0-elfun-1` 报告正文未读（7.8-3）。**这两条不阻塞本页交付，但阻塞 B/C 的落地。**

### 结论
**GO** —— 增项 ⑦ 已独立成页、事实与选项齐备、原件齐带三元组，且未改任何脚本/用例/实现/主单；口径是否变更完全留给你一行字裁决。

# RAND-PARITY 第 1 段 · ML 侧基线（R2026a 实测，位级）

任务：`TL-L2-RAND-TWISTER-PARITY`（owner: numeric-core-lead），本文件只覆盖**第 1 段的 ML 侧**。
TL 侧**本文件不含任何数字**——构建窗（05:46 起）正开着，按「同一 exe 原则」与「窗内不取 target 指纹」，
TL 全部数值必须等关窗后用**同一个**新 exe 一次采全批，不许拿旧锚数与新锚数拼表。

写下时间：2026-12-11 05:57（构建窗运行中，本文件纯 ML 侧，未触碰 target）。
修订：v2 06:04 按 Leader 05:59 裁定 —— A2 改双字并写入单字**反例锚**、`seed 0 → 5489` 升为独立「硬约束」节、
状态级证据补全 624 字逐字、MATLAB `uint32` 饱和坑单列为**探针坑**（§7）。

---

## 0. 环境与产物指纹（全部为本机实跑）

| 项 | 值 |
|---|---|
| MATLAB | `D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe` |
| 版本行 | `MATLAB_VERSION|26.1.0.3203278 (R2026a)` |
| 调用 | `Start-Process -ArgumentList @('-sd','F:\tl_tmp\lastwarn\rand','-batch',<script>)`；两次均 `EXITCODE=0` |
| stderr | 两次均 0 B / `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855`（空） |

| 文件 | BYTES | LF | CR | SHA256 |
|---|---|---|---|---|
| `ml_rand_matrix.m` | 2,113 | 52 | 0 | `7D861296498985F2F6E1F8C5D90863393D954783701DD9506ECB62B63FA10889` |
| `ml_rand_matrix.out.txt` | 5,466 | 52 | 52 | `43D539814F398CB0E5E1A242C0140204B4078CBCC6F4CA997164762D4E513310` |
| `ml_rand_state625.m` | 722 | 23 | 0 | `DA4301FCE36DC1E2F01E2652263660D6F224B17EC32421A772F707D252205313` |
| `ml_rand_state625.out.txt` | 33,676 | 10 | 10 | `799B3164855E6CA6031AFBDB7C1D8D5CD5DB4979A0D910F50A91AA8836BA1689` |
| `_mt_ref.py` | 1,783 | 50 | 0 | `FA9F813B80BC4DF90D93F3171B94BA34C89F6EDFAD098C747BB33AD423269E96` |
| `_mt_ref.out.txt` | 1,708 | 9 | 9 | `7AA44FEE54E074AAFC29006FD83469FFDDCC33D8861C9637E7173886357622B6` |
| `_mt_formula.py` | 2,518 | 64 | 0 | `E099BB5AD893D7AF43C75DD2CBB13AEEF86307C8195383B7FF779406A5F60D34` |
| `_mt_formula.out.txt` | 1,630 | 11 | 11 | `3968702EF18E52318E925551769B492AD124E4C0400BE674E4AEF05746563C86` |
| `_mt_chain.py` | 2,239 | 66 | 0 | `9C42C6C99D7D6A200D3B7E3AF627D98C502BD585B2B021CCF141063DEDABAE2B` |
| `_mt_chain.out.txt` | 528 | 5 | 5 | `9F68F620A059C8970ADADF2FDAD6403804FC0F7472014CA0CCAEE89C1E5E8B1A` |
| `_mt_state625.py` | 2,220 | 54 | 0 | `AA81E6BDEE13D63E4CA07AD8F650A76D155F744762B303AB67EC1CF21195BD9A` |
| `_mt_state625.out.txt` | 1,532 | 8 | 8 | `DAC934985FE51A65A3341EE96C3B7D137F11C907B0D3600E626AEAB47B881699` |
| `ml_rand_streampos.m` | 1,239 | 27 | 0 | `4F52FF01A04EFAA6C1D5427CE7E7D6FDA6935F07F420A7F67F9C2C24C075D81C` |
| `ml_rand_streampos.out.txt` | 460 | 8 | 8 | `A2A5E55953BD75FFE4BB2ACB1468E88C695FF915425B1B81A130575F5EF38521` |
| `_mt_streampos.py` | 1,998 | 61 | 0 | `A008D3DBC7148CDECF33F6C1DD0F9ACEAC6E2EA5EC86CBD1DCB0EC334C86C4B4` |
| `_mt_streampos.out.txt` | 576 | 5 | 5 | `6128D306D5D49FBE23C4BDBD75F80378093A903EE0551AED7ABC492FB86AF10D` |

目录：`F:\tl_tmp\lastwarn\rand\`（纯 ASCII 路径，规避坑 89）。`-sd` 不用 CJK，脚本内不出现非 ASCII 字符。

种子集：`0, 1, 42, 20261211`；每 seed 采 `rand5 / rand33 / seq11 / randn5 / randi5`，且 **`rng(s)` 与 `rng(s,'twister')` 两条路径各采一遍**。
值的格式 `%.17g`（17 位有效数字足以双向精确往返一个 double）。

---

## 1. 硬锚 A1（值）——**成立，位级确认**

```
rng(0,'twister'); rand
ML 实测 %.17g : 0.81472368639317894
ML 实测 hex   : 7BBA8A683712EA3F
参考实现 hex  : 7BBA8A683712EA3F        -> EXACT_MATCH=True
```

Leader 给的 15 位形式 `0.814723686393179` 与该 double 一致（四舍五入到 15 位即得）。
**A1 可以作为「第一断言」原样写进第 2 段设计。**

## 2. 硬锚 A2（转换公式）——**必须是双字；单字版作为反例锚保留在文档里**

### 2.1 正确形式（照抄这句）

```
rand_k = ((a >> 5) * 67108864 + (b >> 6)) * 2^-53
```

- `a`、`b` 是**相邻两次 MT19937 输出**（tempered 32 位字）：`a` 在前（第 2k-1 个），`b` 在后（第 2k 个）。
- **顺序不可颠倒**：交换后得 `0.13547700505497817`（§2.3 的 P3），不是"差不多"，是彻底另一个数。
- 每个 `rand` **消耗 2 个 32 位字**；`rand(1,n)` 顺序消耗 2n 字（不能只拿 1 个字去凑 53 位）。

位级核对（seed 0 → `mt[0]=5489`，`a`=w1=`3499211612`、`b`=w2=`581869302`）：

```
P2 双字 : 0.81472368639317894  hex=7BBA8A683712EA3F  EXACT_MATCH=True
```

### 2.2 反例锚（**不许照这条实现**）

```
错误写法：((a >> 5) * 67108864 + (a >> 6)) * 2^-53      ← 两个移位都作用在同一个字上
错误结果：0.81472369145396117      hex = ED46426B3712EA3F
与真值差：delta = +5.061e-09
```

**为什么必须把错的这版也写进文档**：它只差 5e-9，用 `abs(err) < 1e-6` 一类宽松判据**会直接放过**，
但它在第 9 位有效数字上就已经错了 —— 之后所有位级对拍全部失效却看不出来。
下一个照单字版实现的人会看到"差 5e-9，大概是浮点误差"，然后一路错下去。这是本单最容易顺着走偏的一步。

### 2.3 排他性（不是巧合，是排除）

| 候选 | 值 | hex | 命中 |
|---|---|---|---|
| P1 单字 `(a>>5)<<26 \| (a>>6)` | 0.81472369145396117 | `ED46426B3712EA3F` | ✗ (+5.061e-09) |
| **P2 双字 `(a>>5)<<26 \| (b>>6)`** | **0.81472368639317894** | **`7BBA8A683712EA3F`** | **✓** |
| P3 双字颠倒 `(b>>5)<<26 \| (a>>6)` | 0.13547700505497817 | `B41B097D4F57C13F` | ✗ |
| P4 64 位缩放 `a*2^-32 + b*2^-64` | 0.81472369193459793 | `D455846B3712EA3F` | ✗ (+5.541e-09) |
| P5 只取高 27 位 `(a>>5)*2^-27` | 0.81472368538379669 | `000000683712EA3F` | ✗ (-1.009e-09) |

五种写法里只有 P2 位级相同，其余四种全被排除 —— 含两种"只差 5e-9、看着像浮点误差"的。

## 3. 硬约束：`seed 0` 被特判成 `5489`（**比 A2 更危险**）

```
mt[0] = 5489       当 seed == 0
mt[0] = seed       其余 seed 原样
mt[i] = 1812433253 * (mt[i-1] ^ (mt[i-1] >> 30)) + i     (i = 1..623, mod 2^32)
```

**假通过形态（必须进实现者的验收清单）**：照抄 `mt[0] = seed` 时 ——

- `rng(0)` 及一切以 0 为种子的用例**全错**；
- 而 `rng(1)`、`rng(42)` **恰好全对**。

也就是说，只拿 1 和 42 做冒烟测试的实现会**静默通过**，直到有人用 `rng(0)`（MATLAB 的默认种子）才炸。
A2 写错会当场失败，这一条会假装成功 ⇒ 必须作为独立硬约束单列，不能埋在公式旁边。

`rng default` 本机实测等价于 `rng(0,'twister')`（状态逐字相同，见 §4）。

## 4. 状态级证据：625 元素 = 624 个字 + 1 个索引位

MATLAB 的 `rng` 快照 `State` 是 **625×1 uint32**：前 **624** 个是 `mt[0..623]`，第 **625** 个是**索引/位置字段**
（本机实测恒为 `624`，含义为"数组已耗尽、下次取值先 twist"）。

逐字比对（`_mt_state625.py` 直接读 ML 原始 dump，不手抄）：

```
STATE625|S625|seed=0       |ML_WORDS=625|WORDS_COMPARED=624|IDX_FIELD=624|FIRST_DIFF=none|ALL_624_WORDS_AND_INDEX_EQUAL=True
STATE625|S625|seed=1       |ML_WORDS=625|WORDS_COMPARED=624|IDX_FIELD=624|FIRST_DIFF=none|ALL_624_WORDS_AND_INDEX_EQUAL=True
STATE625|S625|seed=42      |ML_WORDS=625|WORDS_COMPARED=624|IDX_FIELD=624|FIRST_DIFF=none|ALL_624_WORDS_AND_INDEX_EQUAL=True
STATE625|S625|seed=20261211|ML_WORDS=625|WORDS_COMPARED=624|IDX_FIELD=624|FIRST_DIFF=none|ALL_624_WORDS_AND_INDEX_EQUAL=True
STATE625|S625DEF|seed=0    |ML_WORDS=625|WORDS_COMPARED=624|IDX_FIELD=624|FIRST_DIFF=none|ALL_624_WORDS_AND_INDEX_EQUAL=True
DEFAULT_EQ_EXPLICIT|seed=0|True
STATE_VERDICT|ALL_SEEDS_ALL_625_EQUAL=True
```

**4 seed × 624 字 = 2,496 个字逐字相等**，索引位 5 次全为 `624`，`rng(0)` 与 `rng(0,'twister')` 状态完全相同。
即初始化函数、`seed 0` 特判、625 元素布局**三件事同时**被状态级证据钉住，不是只靠 5 个取值。

状态前 5 字（供 TL 侧肉眼快对，`ml_rand_matrix.out.txt:6/18/30/42`）：

```
STATE|seed=0       |first5=5489        1301868182 2938499221 2950281878 1875628136
STATE|seed=1       |first5=1           1812433254 3713160357 3109174145 64984499
STATE|seed=42      |first5=42          3107752595 1895908407 3900362577 3030691166
STATE|seed=20261211|first5=20261211    1922565096 4151327727 3805081631 2283648784
```

## 5. 流位置验证：**「每值 2 字」已被位置级证明**（不只验值）

只有值对得上不算「同流」——同流 = 形状 + 种子 + **同一流内的前置调用位置**。
所以直接读 `State(625)`（索引位）看它每个值推进多少：

```
POS|k=1   |idx=2   |2k=2   |idx_mod624=2  |last_val=0.81472368639317894
POS|k=312 |idx=624 |2k=624 |idx_mod624=0  |last_val=0.51859494251053817
POS|k=313 |idx=2   |2k=626 |idx_mod624=2  |last_val=0.97297455476386252
POSW|k=1  |mt1=2601187879|mt2=3919438689|mt3=2270374771|mt624=3518038711
POSW|k=312|mt1=2601187879|mt2=3919438689|mt3=2270374771|mt624=3518038711
POSW|k=313|mt1=286295693 |mt2=210093539 |mt3=30166760 |mt624=57151380
SEQEQ|rand1x313_vs_loop|1
```

三条结论：

1. **`k=1 → idx=2`**：每个值推进 **2 个字**，不是"1 个字凑 53 位"。
2. **`k=312 → idx=624`，且 624 个字一字未变**（`mt1..mt624` 与 k=1 完全相同）⇒ 恰在第 312 个值之后数组用尽、**尚未** twist。
3. **`k=313 → idx=2`，且 624 个字全变**（`mt1` `2601187879 → 286295693`）⇒ 第 313 个值**跨过一次状态重生成**，索引回绕正确。

三格的值再与独立实现比 bit：

```
SLOT|k=1  |ml=0.81472368639317894|ref=0.81472368639317894|EXACT_MATCH=True
SLOT|k=312|ml=0.51859494251053817|ref=0.51859494251053817|EXACT_MATCH=True
SLOT|k=313|ml=0.97297455476386252|ref=0.97297455476386252|EXACT_MATCH=True
STREAMSIDE_VERDICT|ALL_SLOTS_MATCH=True
```

另加一条对照：`rand(1,313)` 与「循环 313 次单值 `rand`」结果**完全相同**（`SEQEQ=1`）⇒ 形状不改变耗字方式。

**因此「同流」现在有位置级证据**，不再只是"值对上了"。

### 5.1 对 TL 的含义（这句必须留住，别被简化成"改一行"）

**TL 现在的 `(state>>11)*2^-53` 是 LCG 的「单字映射」，与 MT 的「双字映射」连耗字速率都不同**：
1 字/值 vs **2** 字/值；状态一个是 **u64**（`random.rs:336-341`）、快照出去是 **1×2 double `[lo,hi]`**（`rng.rs:435-441`），
另一个是 **624 字 + 1 索引位**。所以这不是"换个转换公式"能对齐的事，是**换生成器**。

## 6. 值级链式复核：20/20 位级相等

用 `_mt_chain.py` 读 ML 的 `rand5` 记录（不手抄），逐值比 bit 模式：

```
SEED|0        |v1=MATCH v2=MATCH v3=MATCH v4=MATCH v5=MATCH
SEED|1        |v1=MATCH v2=MATCH v3=MATCH v4=MATCH v5=MATCH
SEED|42       |v1=MATCH v2=MATCH v3=MATCH v4=MATCH v5=MATCH
SEED|20261211 |v1=MATCH v2=MATCH v3=MATCH v4=MATCH v5=MATCH
CHAIN|VALUES=20|MATCHED=20|ALL_MATCH=True
```

即：`MT19937-32 + seed0→5489 + 双字 27/26 映射` 已能对 **4 个 seed × 5 个值 = 20 个 double** 位级复现 R2026a 的 `rand`。
这 20 条是第 2 段设计可以直接用的断言底本。

## 7. ML 侧其他实测（供 TL 侧比对，不作结论）

- `rand(3,3)` 的 9 个值与 `rand(1,5)` 的前 5 个**同前缀**（`ml_rand_matrix.out.txt:1-2`）⇒ 按列优先顺序线性消耗，不按行、无分块重启。
- `rng(s)` 与 `rng(s,'twister')` 在**全部** 5 类量上输出相同、`Type` 均为 `twister` ⇒ 默认路径就是 twister，不存在第二套"默认算法"。
  **这条对「名字只是标签」是加分的**：ML 自己也把两种写法归一到同一个 twister，`Type` 字段只是标签。
  与 TL 侧 `stats\random\rng.rs:503` 把 `"twister"|"default"|"runmat-lcg"` 同映射、`:840`/`:954` 一律填 `"twister"` 形成对照。
- `randn5` / `randi5` 与 `rand` 的流不同（各自算法不同），三者都从同一 twister 状态取字；本段只登记 ML 值，TL 侧怎么对齐留给第 2 段。

## 8. 探针坑（**独立一条，不是本单的证据问题**）

**坑：MATLAB 里 `uint32 数组 * 标量 double` 的结果仍是 `uint32`，溢出时饱和，不报错、也不升级成 double。**

- **触发条件**：整数类数组（`uint32` 等）与**标量** double 做四则运算。MATLAB 允许这种混合
  （"integers can only be combined with integers of the same class, **or scalar doubles**"），结果类型仍是原整数类，溢出即**饱和**到该类型的上下界。
- **实测后果**：`171 * 67108864` 在 `uint32` 下本该是 `1.147e10`，饱和成 `4294967295`；再 `* 2^-53` 舍入成 **0**。
- **正确做法**：**先把字转成 `double` 再算**（`_mt_formula.py` 即如此，直接给出位级正确结果）。
- **判别信号**：位运算 / 位重构脚本算出"整 0""整上界（2^32-1）""整下界"，先怀疑饱和，不要怀疑公式。
- **建议坑表一行**：`MATLAB uint32*scalarDouble 饱和 | 位重构脚本得 0 或 2^32-1 | 先把字转 double 再算`。

## 9. 作废的探针（**不可引用**，成因即 §8）

`_mt_ref.py` 里那行 `ANCHOR|stateword1_uint32|5489|conv_alt|0` 中的 `conv_alt=0` 是**探针错**，不是公式错（`uint32` 饱和，§8）。
**该行数值作废**，任何地方不得当作"公式不匹配"或"公式匹配"的证据；正确结果以 `_mt_formula.py` 的 P2 行为准。

## 10. 未实测 / 未决

1. **TL 侧一切数字**：窗内不碰 `target`，且禁止拿旧 exe 的锚数与新 exe 拼表 ⇒ 全部待关窗后单次采样。
2. **`randn` / `randi` 未对齐，不得读成已对齐**：`randn` 走的是另一种耗字方式（与 `rand` 不同流），`randi` 另有拒绝采样路径；本文件只登记了它们的 ML 输出，**未做任何 TL 对照**，不作为「已对齐」的依据。
3. 负数/超大 seed（>2^32）、`rng('shuffle')`、`rng(seed,'simdTwister')`/`'combRecursive'` 等非 twister 算法**完全未测**，不在本段范围。
4. `rand` 的 `single` 精化路径（`rand('single')`）未测。
5. **不要**把本文件当成"TL 与 ML 一致"的证据：目前只证了"ML 侧可以被 MT19937 精确复现"，TL 侧仍是 0 证据。

## 11. 第 2 段设计「第一断言」——按此原文写死

```
rng(0,'twister'); rand  ==  0.81472368639317894        (hex 7BBA8A683712EA3F)

硬约束 1（种子映射）: mt[0] = 5489 当 seed==0；否则 mt[0] = seed
                      mt[i] = 1812433253*(mt[i-1] ^ (mt[i-1]>>30)) + i    (i=1..623)
                      反例风险：写成 mt[0]=seed 时 rng(0) 全错、rng(1)/rng(42) 恰好对（静默通过）
硬约束 2（转换）   : rand_k = ((a>>5)*67108864 + (b>>6)) * 2^-53
                      a = 第 2k-1 个 tempered 32 位输出，b = 第 2k 个；顺序不可颠倒；每值耗 2 字
                      反例锚：写成 ((a>>5)*67108864+(a>>6))*2^-53 得 0.81472369145396117（差 +5.061e-09）
硬约束 3（状态布局）: State 625 元素 = 624 字 + 索引位（静止态 624）；rng default == rng(0,'twister')
                      流位置判据：k 次 rand 后索引位 == 2k（2k==624 时数组耗尽未 twist，2k>624 时已 twist 并回绕）
硬约束 4（生成器）  : 这是「换生成器」不是「换转换公式」——
                      TL 现行 (state>>11)*2^-53 是 LCG 单字映射（1 字/值、状态 u64、快照 1x2 [lo,hi]），
                      与 MT 双字映射（2 字/值、状态 624 字 + 索引位）连耗字速率都不同，改一行无法对齐。
```

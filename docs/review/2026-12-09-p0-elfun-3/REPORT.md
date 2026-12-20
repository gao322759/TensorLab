# elfun-3 报告：`secd` / `sech` 收尾（elfun 26 函数第 3 批）

- 任务：`TL-P0-ELFUN-3`
- 负责人：`toolbox-lead`（L7 工具箱与对标）
- 证据目录：`docs\review\2026-12-09-p0-elfun-3\`（`before\` 改前副本；`probes\` 全部 raw / 脚本 / 三元组）
- 基座：`target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe`
  - bytes **180,750,848** / mtime **2026-12-08T14:06:05.312Z** / sha256 **`C6BAF9809B468271FF43868B8CEC6C66D0B9D068C38F516868F33F310CCDDAAD`**
- **`.m` 由 exe 运行期从磁盘读取（`Engine::mount_toolbox()` 逐目录 `addpath`），本批未重建 Rust、未改任何 Rust 源**。本轮所有通过数字是「旧 exe + 新 `.m`」组合的结果；**该 exe 不是最终验收基座**，`TL-FINAL-REGATE` 须在最终基座上重跑本批用例并复核 §8。

---

## §0 结论摘要

1. **两函数均有真实缺陷，均已修**，且修法都带「临时绕行·非根治」声明与撤绕行条件（§2）。
2. **门禁**：改前 `--category elfun` **198 passed / 0 failed**；改后 **200 passed / 0 failed**（新增 2 条，见 §1.2），五分类（failed / timeout / crash / warn / known / skipped）**全 0，零新增**；本批两函数专项 **16 passed / 0 failed**（§4）。
3. **树指纹**：`T_ELFUN3_PRE`（改前）与 `T_ELFUN3`（终态）都已挂，含 scoped（全项目，956）与 toolbox 子集（529）两个 digest，口径与 runtime 对齐（§4.3）。
4. **判别力**：新增 2 条用例均为**实测级必红**（改前字节 `addpath` 前置真跑，raw 见 §5），本批**没有**守门用例。
5. 另登记 **4 项跨层缺陷**（`cosd` 大幅角归约、复数除法不缩放、空逻辑掩码复数赋值、`mat2str` 复数精度），只登记不跨层修（§6）。

---

## §1 交付物

### 1.1 改动的实现（L7，`toolbox\ml-elfun\`）

| 文件 | 改后三元组 | 改前副本（`before\`） |
|---|---|---|
| `secd.m` | **958 B** / LF 22 / CRLF 0 / `BB5162BDDDE451E7610345747EFFEA2B54717C763FA00CDB8FCBA4EF19DB263C` | 469 B / LF 14 / `BC114DAD4298AC948B9AE74ADD9DEC1F19305AF5D85F1579F2F8E5B0520E957E` |
| `sech.m` | **1,669 B** / LF 41 / CRLF 0 / `8919D403B48EEA3C4ACF44A1ECEDBF3B8313FC56405F683A1532526951C5BABD` | 468 B / LF 14 / `863155B476999275E76D0A36AFF631272B9174499E005283E4114167EBD3A8B0` |

两文件均已 `xxx.new` + rename 落地（先 `.tmp\elfun3_cand\` 试改，`WHICH` 证明生效后才动主树；见 `probes\TL_SECD_SECH_CAND.out.txt` 首两行 `which_secd|...\.tmp\elfun3_cand\secd.m`）。

### 1.2 用例（`tests\toolbox_cases\elfun.json`）

- 终值 **18,996 B / LF 555 / CRLF 0 / `22723669928E9114D05DC5DDCAE1CDF88B36F310DEB3CF173D6ABE3BB34B8C3F`**（改前 198 条时的 18,677 B / `4F9C981C…9D33`）。
- 用例总数 198 → **200**；`secd` 7 → **8**、`sech` 7 → **8**（每函数仍满足 3 正常 + ≥2 临界 + 2 异常）。
- 新增两条（均 boundary）：
  - `y=secd([1e6 1e9 1e15]);  % 判别用例(实测级)…`
  - `y=sech([710+1i 715+1i 1000+1i]);  % 判别用例(实测级)…`
- 尾注释安全性的依据与 elfun-2 同：`toolbox_compare.mjs` 把 `c.code` 单独成行写入生成脚本，后续语句另起行。

---

## §2 缺陷与修复（2 项，逐项）

### D-3.1 `secd`：|X| 较大时跟随内核 `COSD` 归约失准（1e15 处相对误差 4.81e-3）

**事实（实测）**：

| 表达式 | R2026a | TL 改前 | 相对误差 |
|---|---|---|---|
| `secd(1e6)` | 5.7587704831436337 | 5.758770483205252 | 1.07e-11 |
| `secd(1e9)` | 5.7587704831436337 | 5.7587704459085636 | 6.5e-9 |
| `secd(1e15)` | 5.7587704831436337 | 5.7865807126105562 | **4.81e-3** |

**根因（证据链）**：`secd` 原实现 `y = 1 ./ cosd(x)`，而内核 `cosd` 是 builtin（`TL_WHICH`：`which(cosd) = built-in (RunMat builtin: cosd)`），其在 |X| 较大时按弧度归约：`cosd(1e9)` 相对误差 6.47e-9、`cosd(1e12)` 7.06e-6、`cosd(1e16)` 5.90e-2（`probes\CMP_BEFORE.txt` p13–p21），而 R2026a 的 `cosd` 做**精确度数归约**，故 `cosd(1e6)=cosd(1e9)=cosd(1e15)=cosd(1e16)=cosd(280)=0.17364817766693033`（`ML_SECD_SECH2.out.txt` c06–c12）。

**修法**：实入参先做**精确度数折叠** `mod(x,360)`（IEEE fmod 精确，TL 的 `mod` 与 R2026a 逐位一致：`mod(1e15,360)=280`、`mod(1e16,360)=280`、`mod(2.5e15,360)=160`、`mod(-90,360)=270`、`mod(-270,360)=90`，见 c01–c11），再取 `1./cosd(...)`；复入参路径不变。

**修后**：`secd(1e6)=secd(1e9)=secd(1e15)=5.7587704831436461`，与 R2026a 相对误差 **2.2e-15**（差异来自 `cosd(280)` 两侧末位 2e-16 级）。

**声明**：代码内写明「临时绕行·非根治」；**`COSD` 的归约修好后应判定本绕行能否撤**（与 `sind` 那条同批处置）。

### D-3.2 `sech`：复数入参在大实部处得 `NaN+NaNi` 或错误的 0

**事实（实测）**：

| 表达式 | R2026a | TL 改前 |
|---|---|---|
| `sech(1000+1i)` | `0` | `NaN+NaNi` |
| `sech(711+1i)` / `sech(715+1i)` | `0` | `NaN+NaNi` |
| `sech(-1000+1i)` | `0` | `NaN+NaNi` |
| `sech(710+1i)` | `4.8370955389161314e-309 - 7.5333299572017447e-309i`（亚正规） | `0` |
| `sech(700+2i)` | `-8.206146406127382e-305 - 1.7930757021148581e-304i` | `0` |

**根因（两段，均实测）**：
1. `cosh(710+1i)`、`cosh(711+1i)` 两侧一致（`b01`/`b05`：`6.035e307+9.399e307i` / `Inf+Inf i`）⇒ **错不在 `cosh`**。
2. 错在**复数求逆不缩放**：`1/(inf+inf*1i)`、`1/(inf+1i)`、`1/(1+inf*1i)`、`1/(inf-inf*1i)` R2026a 全给 `0`，TL 全给 `NaN+NaNi`；而 `1/(a+bi)` 的 `a²+b²` 一上溢就把亚正规结果压成 `0`（`a01`–`a05`、`h26`）。
3. 复入参经 `1./c` 求逆后仍被 `maxError` 当作数值比较 ⇒ 直接判红。

**修法**：仅在**复入参**且被污染的元素上修补，正常元素一字不动（零回归面）：
- `cosh` 任一分量为 `Inf`（溢出段）⇒ 该元素取 `0`（与 R2026a 的 `1/(Inf+bi)=0` 一致）；
- 求逆上溢成 `0` 且 `cosh` 有限（亚正规段）⇒ 用**缩放式**重算：`m=max(|a|,|b|)`、`s=1/m`、`u=a·s`、`v=b·s`、`d=u²+v²`，结果 `(u·s)/d - i(v·s)/d`。

**修后**：`sech(710+1i)` 与 R2026a **逐位相同**（`4.8370955389161314e-309 / -7.5333299572017447e-309`）；`1000+1i`、`711+1i`、`715+1i`、`-1000+1i` 全为 `0`；`sech([1+1i 2])`、`sech(1+1i)` 等既有取值不变（末位差 ≤1 ulp）。

**附带发现的工具坑（已规避，登记于 §6.3）**：当前内核在「**空逻辑掩码 + 复数标量**」上的 `y(mask)=0` 会报 `A(I)=B` 元素数不匹配（`probes\TL_MASK_PROBE.out.txt` k01–k09；非空掩码正常）。故两处赋值均加 `if any(any(...))` 守卫。

---

## §3 探针体系

- 生成器：`gen_secdsech.cjs`（89 条）、`gen_secdsech2.cjs`（43 条）；两侧脚本由**同一份列表**生成，内容逐字一致（`ml_secdsech.m` / `tl_secdsech.m`）。
- 比对器：`cmp_secdsech.cjs` —— 解析 `<id>|<expr>|<real>|<imag>`，按双精度重比，`±Inf` 保号、`NaN==NaN` 视为相同，相对差 ≤1e-12 记同。
- **输出格式必须拆 real/imag**：TL 的 `mat2str` 对**复数整体**只打约 5 位有效数字（`secd(45+45i)` 打出 `0.7466+0.4896i`），而 `real/imag` 两个实标量走 17 位正常 ⇒ 本轮所有探针一律拆成 real/imag 两个实标量输出。elfun-2 若有靠复数整体 `mat2str` 判同的地方，应按同一口径复核（本条已列入 §8）。
- 改前/改后比对：**89 条探针 67/89 同 → 75/89 同**（差值 22 → 14）；剩余 14 条全部是「极点邻近条件数」与「`cosd` 内核缺陷」两类，逐条归属见 §8。
- 43 条归属探针：37/43 相同，6 条差异 → 4 条为复数求逆内核缺陷（a01/a03/a04/a05）、2 条为 `single` 精度差（d05/d06，见 §6.5）。

---

## §4 门禁与树指纹

### 4.1 改前基线（不做任何改动，同一冻结锚）

```
node tests\toolbox_compare.mjs --category elfun --timeout 60 --tensorlab <锚>
=> 198 passed, 0 failed, 0 timeout, 0 crash, 0 warn, 0 known, 0 known-case, 0 skipped
```
raw：`probes\TL_ELFUN3_BASELINE.out.txt`（**1,673 B / LF 32 / CRLF 0 / `CAF5D728608526641A166281086FC688E1088D6E835F1F23CDD3B7B30B42DA56`**）

### 4.2 改后门禁（落地 2 个 `.m` + 2 条新用例之后）

```
[全类] 200 passed, 0 failed, 0 timeout, 0 crash, 0 warn, 0 known, 0 known-case, 0 skipped
[两函数 --only-fn secd,sech] 16 passed, 0 failed, 0 timeout, 0 crash, 0 warn, 0 known, 0 known-case, 0 skipped
```
- `probes\TL_ELFUN3_FINAL_FULL.out.txt`：**1,673 B / LF 32 / CRLF 0 / `DC9F2E99DCFA9FE90FDAEE8C2F1B98EA2EB77FB384D32D8D602E0C5880AFE46E`**
- `probes\TL_ELFUN3_2FN.out.txt`：**430 B / LF 8 / CRLF 0 / `EE2E68059BCC3A7CBEFFAB5AA69D66459272D33E40659818F66141145777BC6B`**
- 说明：`probes\TL_ELFUN3_SECDSECH.out.txt`（430 B / LF 8 / `1E9E061280AB6E4E15292997CC1C6AD5C1824C6842DA3898AD22AB186EF25304`）是**加用例前**的两函数 14/0 跑，只作过程证据，**不是终值**。
- 用例账：198（改前）+ 2（新增）= **200**；`passed` 只增不减、`FAIL` 仍为 0。
- **五分类零新增**：改前/改后两次全类跑的 failed / timeout / crash / warn / known / skipped 均为 0。
- 门禁 raw 头部含 26 行逐函数进度行与桶计数行；`\t[VM n ms]` 之类每轮变动的项不参与跨运行比较。

### 4.3 树指纹（**本轮 200/0 对应的是树 `T_ELFUN3`**）

口径 v2（与 runtime 的 `T_FMT` 清单同扫描根同排除规则，脚本 `tree_digest2.cjs`，一次输出两个 scope）：

```
扫描根：F:\软件开发\TensorLab（全递归）
排除：target/  .tmp/  docs/review/  third_party/  .git/  node_modules/（整棵剪掉）
行    = 相对路径(正斜杠) <TAB> bytes <TAB> sha256(大写)
排序  = 相对路径 ASCII 序数升序（JS 默认字符串比较，不区分区域）
digest= sha256( 行以 \n 连接 + 末尾 \n )，UTF-8 无 BOM，无头无尾
```

| 指纹 | 时点（UTC+8） | scoped（全项目） | toolbox 子集 | 清单文件 |
|---|---|---|---|---|
| `T_ELFUN3_PRE`（改前） | 2026-12-09 03:37 | 956 个 `.m` / 350 目录 / **`C7F259121ED5AA3958114BACEBD78FFA2341F99AF1282FFED235612DFF476B4E`** | 529 / 285 / **`162ACAFA16070F3818CC9AEC04E52AF20635FF51D673E5FAE2B4A670BEED2FEE`** | `probes\TREE_ELFUN3_PRE.txt`：106,282 B / LF 1004 / CRLF 0 / `D43EF259B1B5646BEC22D3D21C707649F3294A08F394286E20EC07F2045D1DFD` |
| `T_ELFUN3`（终态） | 2026-12-09 03:56 | 956 / 350 / **`E56AF5AD4A4DAAA318F0F920702956879174CACB28329A825A845F2F1107EC2C`** | 529 / 285 / **`CBE6CAAAE465E8EDE81B376E90A7D42717140F3DCC8C867D87321E090AF8134F`** | `probes\TREE_ELFUN3.txt`：106,275 B / LF 1004 / CRLF 0 / `1F93158D879F1B4DB71B51C870E5A6DBF66BCBD09AC0B10DB8291979D7D91D86` |

- `T_ELFUN3_PRE` 与 elfun-2 的 `T_ELFUN2_CANON` **两 scope digest 完全相同** ⇒ 03:34→03:37 之间树未变动（跨单对账用）。
- `T_ELFUN3_PRE` → `T_ELFUN3` 的差异**只有本批 2 个文件**（`secd.m` 469→958 B、`sech.m` 468→1,669 B）；文件数与目录数不变（529/285、956/350）。
- **基座口径（写死）**：本批证据是「旧 exe（`C6BAF980…`）+ 新 `.m`」组合；`.m` 运行期读盘，故组合成立，但**不是最终验收基座**。

---

## §5 判别力（D6 三级制）

| 新用例 | 级别 | 改前实测（`before\` 字节 + `addpath` 前置真跑） | 改后实测 |
|---|---|---|---|
| `secd([1e6 1e9 1e15])` | **实测级·必红** | `[5.758770483205252 5.7587704459085636 5.7865807126105562]`，相对误差 1.07e-11 / **6.5e-9** / **4.81e-3** ⇒ 超 `tol=1e-9` 判红 | `[5.7587704831436461 ×3]`，相对误差 2.2e-15 ⇒ 绿 |
| `sech([710+1i 715+1i 1000+1i])` | **实测级·必红** | re=`[0 NaN NaN]`、im=`[0 NaN NaN]` ⇒ `NaN` 直接判红（R2026a 为 `4.837e-309…i` / `0` / `0`） | 710+1i **逐位相同**，其余 `0` ⇒ 绿 |

- 证据 raw：`probes\TL_CASES3_BEFORE.out.txt`（556 B / LF 11 / `5AE55E175A9EA90041A01F97CD37F1EB19EBA32B86070F9896608B19E17AE044`），首两行 `which` 证明解析到 `docs\review\...\before\secd.m|sech.m`。
- 同一次跑里还取了既有用例的改前取值（`sech([1+1i 2])`、`secd([45+45i 60])`），与 R2026a 一致 ⇒ 说明**本批新增用例是唯一判别器**，既有用例改前就是绿的。
- **本批没有守门用例**：两条新用例都能在改前字节上跑出 R2026a 不符的数值。**不声明「3 条全红」之类**；本批就是 2 条、2 条都必红。
- 未做变异体级（无必要：改前字节完整在位，实测级更高一档）。

---

## §6 跨层缺陷与口径问题（**只登记，不跨层修**）

### 6.1 内核 `COSD` 大幅角归约不精确（L2/L3）

`cosd(1e6)` 相对误差 1.07e-11、`1e9` 6.47e-9、`1e12` 7.06e-6、`1e13` 2.73e-5、`1e14` 7.33e-5、`1e15` **4.81e-3**、`1e16` **5.90e-2**；R2026a 在同样输入上全等于 `cosd(280)` 的精确值（`cosd(1e6)=cosd(1e9)=…=cosd(1e16)=0.17364817766693033`）。属度数域归约缺失（按弧度归约）。**影响面**：所有 `xxxd` 角度族（`secd`/`cscd`/`cotd`/`atand`/`asind`…）在大幅角上都继承此误差；本批只在 `secd` 做绕行，**其余函数未绕行、也未验证**（见 §8）。

### 6.2 复数除法不缩放（L2/L3）

`1/(inf+inf*1i)`、`1/(inf+1i)`、`1/(1+inf*1i)`、`1/(inf-inf*1i)`：R2026a 全 `0`，TL 全 `NaN+NaNi`；`1/(巨有限复数)` 上面 `a²+b²` 上溢 ⇒ 亚正规结果被压成 `0`（`sech(710+1i)`、`sech(700+2i)`）。**影响面**：所有 `1/复数` 语义（`sech`、`csch`、`asech`、`acsch` 等）在大实部处都可能错。

### 6.3 「空逻辑掩码 + 复数标量」的 `A(I)=B` 报错（L3）

`y` 为复数标量、`mask` 为全 `false` 时 `y(mask)=0` 抛「元素数不匹配」（R2026a 是空操作）；非空掩码、实数数组均正常。已在本批实现里用 `any(any())` 守卫规避；建议内核侧修（属赋值语义，不属我层）。

### 6.4 `mat2str` 对复数整体只打约 5 位有效数字（L3 显示/序列化）

`mat2str(secd(45+45i),17)` 输出 `0.7466+0.4896i`；拆成 `real`/`imag` 两个实标量则 17 位正常。**这不影响门禁**（门禁由脚本内数值比较，不经 `mat2str`），但**影响任何依赖 `mat2str` 打印复数做证据的探针**，属测量口径坑。

**对前两批的复核结论（Leader 要求）：已查，无。**
- 检索方式：在 `docs\review` 全树下用正则 `mat2str\(([A-Za-z_][A-Za-z0-9_]*)\s*,\s*17\)`（= 整值打印，不经 `real`/`imag`）扫描，再对 elfun-1 / elfun-2 的探针生成器与生成脚本逐一核对。
- **elfun-1**（`probes\gen_elfun_prims.cjs` / `prims2…prims5` / `gen_elfun_truth.cjs`，以及其生成的全部 `ml_*.m` / `tl_*.m`）：**一律** `fprintf('… RE=%s IM=%s', mat2str(real(v),17), mat2str(imag(v),17))` —— 无一处整复数打印。
- **elfun-2**（`probes\gen_elfun2_all.cjs` / `gen_elfun2_prims2…4.cjs` / `gen_elfun2_truth.cjs` / `gen_cases6.cjs` / `gen_sind_sign.cjs` 及其生成脚本）：同上一律拆 `real`/`imag`。
- 全树扫到的整值 `mat2str(x,17)` 只有两类：kalman 系列的**实**矩阵（`L2`/`P2` 等，实数不受复数打印位数影响）与本批 elfun-3 的布尔/实数中间量探针（`over`/`under`/`m` 等）。⇒ **前两批无需因本条重跑**。

### 6.5 `single` 入参的精度语义差异（L3，未修、未加用例）

`sech(single(1))`：R2026a `0.64805430173873901`（= double 计算后单次取整），TL `0.64805424213409424`（= 单精度全程计算，末位差 3.2e-8）；`secd(single(60))` 两侧都是 `2`。成因是「m 文件替身 vs compiled builtin」的类型提升差异。**本批不为此加用例**：要复刻得在替身里显式提升到 double 再取整，会改变返回类的语义假设；记入 §8 未验证项，等 Leader 定口径。

---

## §7 与 runtime 树指纹清单的对账（Leader 追问 A / B）

### 7.1 A：两份 956 清单逐行 diff —— **结论「两者皆有」**

证据：`probes\DIFF_MANIFEST.txt`（1,629 B / LF 26 / `02D6D2DD88A18194C89500AB0464EC2101B72F921FB991419EEBDFEAA19DDEB9`）、`probes\DIFF_MANIFEST2.txt`（1,623 B / LF 19 / `70D81735BCF57F37E2BED6B1F9F8A1940778C5E8698132051E7A9B0C2FA00FF2`）；对方清单 `docs\review\2026-12-09-format-compact-loose\mtree_pre_fmt3.tsv`（105,429 B / 964 行 / CRLF）。

| 项 | 实测结果 |
|---|---|
| 集合 | rt 956 / 我 956 / 交集 956 / **仅 rt 0 / 仅我 0** |
| 内容 | **1 个文件**：`toolbox\ml-elfun\realpow.m`，rt=1669 B/`A353B987…8778`，我=1735 B/`071F8FFD…7EE1`（= 我 elfun-2 的改动，落在对方清单 03:09:20 之后） |
| 顺序 | 对方行序与**序数排序**错位 **314/956** 行，首个分歧 index=367（`tests\sickh\k1_spec.m` vs `k10_portability.m`）⇒ 对方实际用 **PowerShell `Sort-Object` 的文化相关 collation**，`_`(0x5F) 排在数字前；对方已在自身报告里更正「ASCII 升序」这一表述 |
| 路径形态 | 对方 `\`，我 `/` |
| 换行 | 对方 CRLF、我 LF（行字节差恰 956 B） |
| 头尾 | 对方 6 头行 + 2 尾行 = **285 B**（105,429 − 105,144 = 285，已复核） |
| digest | 对方 `861035B6…2957` = sha256( **`rel|bytes|sha` 竖线分隔**、保持文件行序、`\n` 连接、**无尾部换行** )，已由我独立复算逐字符命中；我方 `C7F25912…` 用 §4.3 口径，也已复算命中 |

**交叉双证**：对方按其「正斜杠 + 序数 + tab + 尾部换行」口径复算其 `T_FMT`/`T_FMT_post` 两份清单，得到 **`C7F259121ED5AA3958114BACEBD78FFA2341F99AF1282FFED235612DFF476B4E`** = 我的 scoped digest ⇒ 两套清单**独立同值**，`T0→T_FMT` 唯一差异就是 `realpow.m`。
**我方措辞更正**：先前「两份 956 逐位一致」不成立（1 文件内容不同 + 3 处格式口径不同），已在本表逐项拆开；**「逐位一致」不得再引**。

### 7.2 B：scoped 956 里有多少非源码、会不会被运行时命中

**(1) 数量：347 个。Leader 早前给的 `463` 作废·算重，实测分解如下**（`probes\CENSUS_M.txt`，8,662 B / LF 293 / `95772645C0219F4C82B1A2F8A71FC0B5C5C0ABA4FA70B0095D234BE07FF92893`）：

> **`463` 作废·算重**：正确值是 **347**（`dist` 231 + `frozen` 116），等式保留 **347 + 80 + 529 = 956**。

| 类别 | 目录合计 `.m` | 其中 `toolbox/` 内 | 说明 |
|---|---:|---:|---|
| `dist/tensorlab-0.3.0-windows-x64/` | 117 | **107** | 另 10 个在 `demos/`（`control_demo.m` 等） |
| `dist/tensorlab-0.2.1-windows-x64/` | 114 | **104** | 另 10 个在 `demos/` |
| `frozen/v0.2.0/` | 111 | **101** | 另 10 个在 `demos/` |
| `frozen/v0.1.0/` | 5 | 0 | **无 `toolbox/` 目录**（5 个 `.m` 在别处） |
| **小计（历史副本，非源码）** | **347** | **312** | 312 + 30（demos）+ 5 = 347 |
| 其余：`tests/` 61（sicpvt 38 + sickh 23）、`demos/` 10、`repro/` 5、`.agents/backup/` 3、`bench/` 1 | 80 | — | 仓库根的 `demos/`，与上表 `demos/` 无关 |
| 合计 = 956 − 529（toolbox） | **427** | — | 347 + 80 + 529 = 956 ✓ |

> **口径声明（重要，勿并列裸数）**：上表两列都能成立，只是统计范围不同——**`117` = `dist\tensorlab-0.3.0-windows-x64\` 整目录下 `.m` 总数；`107` = 该目录 `toolbox\` 子目录内 `.m` 数**；差 **10** = `demos\` 下 10 个 demo 脚本（`control_demo.m`/`fft_demo.m`/`hello_world.m`/`image_toolbox.m`/`matrix_ops.m`/`optim_demo.m`/`plot_demo.m`/`signal_toolbox.m`/`solve_demo.m`/`stats_toolbox.m`）。三个副本结构一致：`dist 0.3.0 = 117/107`、`dist 0.2.1 = 114/104`、`frozen v0.2.0 = 111/101`，**整目录与子目录恒差 10**。本报告此前有把 `117` 当"`toolbox\` 内数量"的表述，**已按口径改写**（数字不改，改的是限定语）。**今后凡报这类数一律带「整目录 / 子目录」限定。**

**(2) 能否被运行时 path 命中：默认不能；有三种已知启动方式能**

- 源码依据（`crates\tl-kernel\src\lib.rs`）：`mount_toolbox()`（:84-110）只取 `toolbox_dir()` 返回的**单一目录**，再用 `collect_toolbox_dirs()`（:515-540）**只递归该目录的子目录**、跳过以 `.` 开头的目录，逐目录 `addpath`。**它不会去扫描 `dist\` 或 `frozen\`。**
- `toolbox_dir()`（:477-512）的候选顺序：`TL_TOOLBOX_DIR` 环境变量 → exe 同级及其上溯 6 层的 `toolbox` / `resources\toolbox` → 编译期 `CARGO_MANIFEST_DIR\..\..\toolbox` → **当前工作目录下的 `toolbox`**。
- 实测（`probes\TL_WHICH.out.txt`，256 B / LF 6 / `CA0723010E09EC77518DD8939882A4957F7834BFFA4623BB5D077F741E0AE2D2`）：以 `target\artifacts\…exe` + 仓库根为 cwd 跑 ⇒ `which(secd)` = `…\TensorLab\toolbox\ml-elfun\secd.m`、`which(sech)` 同目录；`which(cosd)`/`which(cosh)` = `built-in (RunMat builtin)`。**门禁就是这个启动方式。**
- **能命中的情形（按"有没有可启动 exe"分档，全部单列）**：
  - **有 exe 的两个根**（`dist\tensorlab-0.3.0-windows-x64\`、`dist\tensorlab-0.2.1-windows-x64\`，各 **3 个 exe**：`tensorlab.exe` / `tensorlab-desktop.exe` / `tl-mcp-server.exe`）：
    1. 直接用 **`dist\*\tensorlab.exe`** 启动（exe 同级的 `toolbox\` 会命中——`toolbox_dir()` 第 2 候选"exe 同级及上溯 6 层"）⇒ 会 `addpath` 发行包里的**旧副本**，而不是仓库 `toolbox\`；
    2. 在 `dist\*` 目录内以该 exe 启动（cwd 候选 `.\toolbox` 命中）；
    3. 显式设置 **`TL_TOOLBOX_DIR`** 指到该目录（第 1 优先候选）。**这是门禁脚本层面的缺口**：门禁必须显式断言该变量未设置（已同步 platform）。
  - **没有 exe 的两个根**（`frozen\v0.2.0\`、`frozen\v0.1.0\`，**递归实测 exe = 0**）：
    - **「①exe 在 frozen 内」这条路不成立，不列入**——那里根本没有可启动的 exe，谈不上"从它启动"；
    - `frozen\v0.2.0\` 只能经 **cwd 兜底**（cwd 落在该目录且调用方传入的 exe 在别处，`.\toolbox` 命中）或 **`TL_TOOLBOX_DIR`** 命中；
    - `frozen\v0.1.0\` 连 `toolbox\` 目录都没有（其 5 个 `.m` 在别处），上述两条也命中不到 `.m` 替身。
- **历史副本到底装了什么（`probes\LEGACY_TOOLBOX_CENSUS.txt`，生成器 `legacy_toolbox_census.cjs`）**：

| 候选根 | `.m` 数 | 与主树基名交集 | 同内容 | **内容不同（旧实现）** | 主树无此名 |
|---|---:|---:|---:|---:|---:|
| `dist/tensorlab-0.3.0-windows-x64/toolbox` | 107 | 107 | 84 | **23**（`c2d`/`d2c`/`d2d`/`isdt`/`minreal`/`tf2zp`/`regionprops`/`ga` …） | 0 |
| `dist/tensorlab-0.2.1-windows-x64/toolbox` | 104 | 103 | 51 | **52** | 1 |
| `frozen/v0.2.0/toolbox` | 101 | 100 | 46 | **54** | 1 |
| `frozen/v0.1.0/toolbox` | 根不存在 | — | — | — | — |

- **对本批（elfun 26 函数）的专项判定：elfun 26 个函数在四个候选根里命中数 = 0**（`secd.m`/`sech.m` 也一个都没有）。因此：
  - 从候选根启动**不会**让本批 200/0 变成**假绿**——那 26 个函数根本没有旧副本可挂，会解析不到 `.m` 替身（`cosd`/`cosh` 等 builtin 除外）⇒ 结果是**假红或崩溃**，方向上比假绿更安全；
  - 真正会被旧副本影响的是 **control / image / optim / stats 等模块**（23 / 52 / 54 个内容不同的旧实现）：从候选根启动会让这些模块**用回旧版**，表现为"改了没生效"；
  - **假绿的唯一入口**是把门禁指到「含新实现的另一份副本」——本仓库不存在这种副本（`dist`/`frozen` 里 26 函数命中 0）。
- **门禁为什么必须固定 `target\artifacts\<anchor>.exe` + cwd=仓库根（写死，供后人复现）**：`toolbox_dir()` 的第 2、4 候选都与 **exe 位置 / cwd** 绑定，而 `dist\*` 与 `frozen\v0.2.0` 下都有 `toolbox\` 目录。只要 exe 换成 `dist` 里那个、或 cwd 落进 `dist\*`/`frozen\*`，`mount_toolbox()` 就会 `addpath` 发行包内的旧副本，盘上源码的改动**看不见**。锚定 artifacts 下的 exe + 仓库根 cwd，实测解析结果才落在仓库 `toolbox\ml-elfun\*.m`（`probes\TL_WHICH.out.txt`）。**换 cwd 或换 exe 前必须先跑 `which('secd')` 自查。**
- **保守处置**：这 347 个副本**留在指纹里**（它们确实在盘上、且确有被解析到的路径），但单列「**改源码后可能读旧副本**」风险。参考既有先例 `TL-LOADPATH-F-SERIES`（解析到旧副本）。
- 补充事实：`frozen\v0.1.0\` 没有 `toolbox\` 目录（其 5 个 `.m` 在 `demos\` 等处），且**两个 frozen 根递归实测 exe = 0** ⇒ frozen 档只能经「cwd 兜底」或「`TL_TOOLBOX_DIR`」命中；`v0.1.0` 连 `.m` 替身都命中不到。

### 7.3 树归属：哪棵树含旧 `realpow.m`、`T_FMT` 与 `T_FMT_post` 是不是同一棵

证据 `probes\DIFF_MANIFEST3.txt`（生成器 `diff_manifest3.cjs`）：同一批 956 文件，**两种 digest 口径各算一次**，再对 rt 的三份清单两两做集合/内容/顺序对账。

| 清单 | 时点 | `realpow.m` | 口径R（竖线+文件行序+无尾换行） | 口径M（TAB+序数+尾换行） |
|---|---|---|---|---|
| rt `mtree_pre_fmt3.tsv` | 03:09:20 | **1669 B / `A353B987…8778`（旧）** | **`861035B6…2957`**（= 其自报值） | `25EA7FD9…478F`（= rt 自己按我口径复算的值） |
| rt `mtree_T_FMT.tsv` | 03:20:01 | **1735 B / `071F8FFD…7EE1`（新）** | —（未提供竖线版） | **`C7F25912…6B4E`** |
| rt `mtree_T_FMT_post.tsv` | 03:21:41 | **1735 B / `071F8FFD…7EE1`（新）** | — | **`C7F25912…6B4E`** |
| my `T_ELFUN3_PRE.txt` | 03:37 | **1735 B / `071F8FFD…7EE1`（新）** | `D4136F41…85BC`（行序是我自己的序数序，仅作口径演示） | **`C7F25912…6B4E`** |

**一句话答案（Leader 的尖锐问题）：**
- 含 **1669 B 旧 `realpow.m`** 的树 = **只有 rt `T0`（03:09:20）**，即 elfun-2 改前树；
- 含 **1735 B 新 `realpow.m`** 的树 = **rt `T_FMT`(03:20:01) + rt `T_FMT_post`(03:21:41) + 我的 `T_ELFUN3_PRE`(03:37) 三者是同一棵**（两两内容差异 **0**、口径M digest 全为 `C7F25912…6B4E`）；
- **`T_FMT` 与 `T_FMT_post` 是同一棵**（内容差异 0、digest 相同）；**不存在"rt 的 FORMAT 验收对应另一棵树"的失配**——它的 T0 是 elfun-2 改前、终态是改后，二者唯一差异就是 `realpow.m`，与 format 改造无关，所以 FORMAT 判定不受影响，树指纹也不存在永久失配：把 rt 的两份终态清单与我的清单放到同一口径就是全等。
- 逐行定位（rt T0 vs my PRE，归一化后）：集合 **0 差异**；内容差异 **1 行** = `toolbox/ml-elfun/realpow.m`（rt 第 845 行 `1669 A353B987…`，我第 646 行 `1735 071F8FFD…`）；顺序错位 **314/956**，首个分歧 index=367（rt `tests/sickh/k1_spec.m` vs 序数 `tests/sickh/k10_portability.m`）。
- **判定：格式不同（口径）+ 1 个文件内容不同（realpow），不是树集合变了；按同一口径（M）重算后两侧 digest 相等。**

**给 rt 的要求（Leader 已接手推动）**：旧 `861035B6…` 应作废并标注"文化 collation 版"，用 `[StringComparer]::Ordinal` 之类的序数路径重算一次（或直接改用我方口径 `tree_digest2.cjs`）。

**另一条必须写进对账口径的警告（Leader 要求，同步给 rt）**：**rt 若以 `T0 ↔ T_FMT` 做 FORMAT 树 diff，必须显式剔除 `toolbox/ml-elfun/realpow.m`（1669 B/`A353B987…8778` → 1735 B/`071F8FFD…7EE1`）这一处，否则归因不纯** —— 这处差异来自我 elfun-2 的 `realpow` 修复，与 format 改造无关；它不影响 42 格 exe 行为结论（`realpow` 与 format 无关），但会让「FORMAT 改动到底动了哪些文件」的归因多出一个无关项。

### 7.4 历史副本差异清单：哪几个函数族的改动会被副本「吃掉」（Leader 要求：给到文件 + 两版 sha）

证据 `probes\LEGACY_DIFF_LIST.txt`（生成器 `legacy_diff_list.cjs`），每个副本文件给出**相对路径 + 副本 sha256 + 主树对应路径 + 主树 sha256**。

**汇总（三个含 `toolbox/` 的候选根，共 129 个内容不同 + 2 个主树无此名 = 131 行）**：

| 函数族（主树目录） | 内容不同的副本数 |
|---|---:|
| `image` | 32 |
| `control` | 28 |
| `signal` | 22 |
| `stats` | 14 |
| `optim_batch` | 12 |
| `stats_extra` | 10 |
| `optim_extra` / `optim_fmincon` / `optim_lsqlin` | 3 / 3 / 3 |
| `stats_pdf` | 2 |
| 主树无此名（2 个副本文件） | 2 |
| **elfun（本批 26 函数）** | **0** |

**判定口径（future 自查用，三步）**：
1. 你要改的文件若在 `dist/*/toolbox` 或 `frozen/v0.2.0/toolbox` 里**不存在**同名 `.m`（如整个 `ml-elfun` 族）⇒ 副本**吃不掉**你的改动，最坏情形是解析不到替身（假红/崩溃）；
2. 若存在且 `sha256` 相同 ⇒ 该副本是同一份内容，副本与主树**同步**，无风险；
3. 若存在且 `sha256` 不同（本例 129 个）⇒ **只要从那三个根启动或设 `TL_TOOLBOX_DIR`，你的改动就会被旧副本吃掉**，必须钉死「artifacts exe + 仓库根 cwd」并断言 `TL_TOOLBOX_DIR` 未设置。
4. 完整 131 行清单（路径 + 两版 sha）见 `probes\LEGACY_DIFF_LIST.txt`；本批 `secd.m`/`sech.m` 属第 1 类（四个候选根命中 0），**不受影响**（§7.2 已给结论）。

---

## §8 未验证 / 不可判清单（**推断级，不得当已验**）

| 项 | 状态 | 说明 |
|---|---|---|
| 其余角度族（`cscd`/`cotd`/`asind`/`atand`/`acscd`/`asecd`/`acotd`/`atan2d`）的**大幅角**行为 | **未验证** | 本批只对 `secd` 做折叠绕行；`cosd`/`sind` 的归约缺陷在这些函数上是否同样外显、是否需要同样绕行，**未测**（推断：同源，极可能同样错） |
| `secd` 极点邻近（`90±1e-7`、`270-1e-9`）的末位精度 | **不可判（条件数）** | 改后相对误差 2.79e-9 / 7.30e-8 / 1.25e-5；根因是 `1/cosd` 在极点附近放大 `cosd` 的 1 ulp 差异，不是实现错误。**未挪采样点、未放宽 tol、未改判据** |
| `secd(90+1i)` 的实部 | 已知残差 | R2026a `0`，TL `2.01e-13`（绝对差 2e-13，相对 1.0）；来源是 `cosd` 复路径，属 §6.1 同族，未修 |
| `single` 入参语义（§6.5） | **未验证 / 待裁决** | 是否要在替身里显式提升到 double，需 Leader 定口径；本批不加用例 |
| `sech` 在 709.5–710.5 带内的复入参 | **部分验证** | `710+1i` 逐位对齐、`710.5+1i` 两侧 `cosh` 都是 `Inf+Inf i` ⇒ 我们与 R2026a 同给 `0`；带内其它点未逐点扫 |
| elfun-1 / elfun-2 探针是否依赖整复数 `mat2str` | **已查，无** | §6.4 复核段：两批全部 `mat2str(real(v),17)`/`mat2str(imag(v),17)` 拆分输出；整值 `mat2str` 只用于实数（kalman 的 L/P 矩阵、本批布尔中间量）⇒ 无需重跑 |
| `dist`/`frozen` 副本被解析到时的行为 | **未验证** | 未实跑「从 dist 启动」这一路径；只做了源码路径分析（§7.2） |

---

## §9 风险与阻塞

| # | 风险 | 影响 | 建议 |
|---|---|---|---|
| R1 | `cosd`/`sind` 归约缺陷仍在（§6.1） | 所有角度族大幅角错；`secd` 现靠绕行，`cscd`/`cotd` 等未绕行 | 开 L2 单修 `cosd`/`sind` 归约；修好后按 §2 的撤绕行条件统一判定 |
| R2 | 复数除法不缩放（§6.2） | `sech`/`csch`/`asech`/`acsch` 大实部错，`sech` 现靠绕行 | 开 L2/L3 单修复数求逆（缩放式）；修好后撤 `sech` 绕行 |
| R3 | `sech` 绕行含「修补式」逻辑（掩码赋值） | 依赖内核 `A(I)=B` 语义；已用 `any(any())` 守卫规避空掩码坑 | 内核修 §6.3 后，可选把守卫去掉并重跑 |
| R4 | scoped 指纹含 347 个历史副本（§7.2） | 从 `dist\*`/`frozen\v0.2.0` 启动或设 `TL_TOOLBOX_DIR` 会 `addpath` 旧副本：control/image/optim 等 23 / 52 / 54 个旧实现"改了不生效"；elfun 26 函数在副本里命中 0 ⇒ 表现为假红/崩溃而非假绿 | 验收/回归一律 `target\artifacts\<anchor>.exe` + cwd=仓库根；**门禁脚本须显式断言 `TL_TOOLBOX_DIR` 未设置**；换 exe/cwd 前先跑 `which('secd')` 自查 |
| R5 | 基座是「旧 exe + 新 `.m`」 | 本批 200/0 不能替代最终基座验收 | `TL-FINAL-REGATE` 在最终基座上重跑 `--category elfun`，并核对树指纹是否仍为 `T_ELFUN3` 或其后继 |

**阻塞：无。**

---

## §11 elfun 26 函数交付账 —— **elfun 26/26 已交付**

**总账（从 `tests\toolbox_cases\elfun.json` 直读，并与改后门禁 200/0 一次对齐）**：函数 **26** 个、用例 **200** 条、`matlab:true` 26/26、`known` 0、`skipReason` 0；门禁 `--category elfun` **200 passed / 0 failed**（§4.2）。

| 函数 | 用例 | 正常/临界/异常 | 经手批次 | | 函数 | 用例 | 正常/临界/异常 | 经手批次 |
|---|---:|---|---|---|---|---:|---|---|
| acosd | 7 | 3/2/2 | elfun-1（未改实现） | | cotd | 8 | 3/3/2 | elfun-2 |
| asind | 7 | 3/2/2 | elfun-1（未改实现） | | coth | 8 | 3/3/2 | elfun-2 |
| acot | 8 | 3/3/2 | elfun-1（+1 用例） | | reallog | 8 | 3/3/2 | elfun-2 |
| acotd | 8 | 3/3/2 | elfun-1（+1 用例） | | realpow | 8 | 3/3/2 | elfun-2 |
| acoth | 8 | 3/3/2 | elfun-1（+1 用例） | | secd | 8 | 3/3/2 | elfun-3 |
| acsc | 8 | 3/3/2 | elfun-1（+1 用例） | | sech | 8 | 3/3/2 | elfun-3 |
| acscd | 8 | 3/3/2 | elfun-1（+1 用例） | | cot | 7 | 3/2/2 | 既有（本会话未动） |
| acsch | 8 | 3/3/2 | elfun-1（+1 用例） | | csc | 7 | 3/2/2 | 既有（本会话未动） |
| asec | 8 | 3/3/2 | elfun-1（+1 用例） | | csch | 7 | 3/2/2 | 既有（本会话未动） |
| asecd | 8 | 3/3/2 | elfun-1（+1 用例） | | nthroot | 7 | 3/2/2 | 既有（本会话未动） |
| asech | 8 | 3/3/2 | elfun-1（+1 用例） | | sec | 7 | 3/2/2 | 既有（本会话未动） |
| atan2d | 8 | 3/3/2 | elfun-1（+1 用例） | | cplxpair | 7 | 3/2/2 | 既有（本会话未动） |
| atand | 8 | 3/3/2 | elfun-2 | | cscd | 8 | 3/3/2 | elfun-2 |

**账的加法**：elfun-1 = 12 函数 / **94** 条（修 9 个 `±0` 差异，+9 用例，全类 192）→ elfun-2 = 6 函数 / +6 条（全类 **198**）→ elfun-3 = 2 函数 / +2 条（全类 **200**）。**12 + 6 + 2 = 20 个函数经我三个批次经手；其余 6 个（`cot`/`csc`/`csch`/`nthroot`/`sec`/`cplxpair`）的用例在本会话之前已入库、我没改过一个字，它们当前全绿，但其判别力级别不是本会话认证的**（`elfun-1` 报告 §2.5 已把它们记为"其余 14 函数 98 条"中的一部分）。

**结论：`elfun` 26/26 已交付**（每函数 ≥ 3 正常 + 2 临界 + 2 异常；26 个函数全绿；无 `known`/`skip`）。若 `TL-FINAL-REGATE` 要复核判别力，前 20 个函数的判别力证据在 elfun-1/2/3 三份报告内，后 6 个函数需要单开一轮"判别力补证"（本会话未做，**不声明它们有判别力**）。

---

## §10 结论

**GO** —— `secd`/`sech` 两缺陷已定位（均带证据链落到具体被调用方）、已修（均带「临时绕行·非根治」声明与撤绕行条件）、已加实测级判别用例；`--category elfun` **200 passed / 0 failed**（改前 198/0），五分类零新增，树指纹 `T_ELFUN3` 与基座三件套齐备，本批无阻塞项。

---

## 附录：证据三元组（完整清单 `probes\TRIPLES.txt`）

| 文件 | bytes | LF | CRLF | sha256 |
|---|---|---|---|---|
| `toolbox\ml-elfun\secd.m` | 958 | 22 | 0 | `BB5162BDDDE451E7610345747EFFEA2B54717C763FA00CDB8FCBA4EF19DB263C` |
| `toolbox\ml-elfun\sech.m` | 1,669 | 41 | 0 | `8919D403B48EEA3C4ACF44A1ECEDBF3B8313FC56405F683A1532526951C5BABD` |
| `tests\toolbox_cases\elfun.json` | 18,996 | 555 | 0 | `22723669928E9114D05DC5DDCAE1CDF88B36F310DEB3CF173D6ABE3BB34B8C3F` |
| `before\secd.m` | 469 | 14 | 0 | `BC114DAD4298AC948B9AE74ADD9DEC1F19305AF5D85F1579F2F8E5B0520E957E` |
| `before\sech.m` | 468 | 14 | 0 | `863155B476999275E76D0A36AFF631272B9174499E005283E4114167EBD3A8B0` |
| `probes\TL_ELFUN3_BASELINE.out.txt` | 1,673 | 32 | 0 | `CAF5D728608526641A166281086FC688E1088D6E835F1F23CDD3B7B30B42DA56` |
| `probes\TL_ELFUN3_FINAL_FULL.out.txt` | 1,673 | 32 | 0 | `DC9F2E99DCFA9FE90FDAEE8C2F1B98EA2EB77FB384D32D8D602E0C5880AFE46E` |
| `probes\TL_ELFUN3_2FN.out.txt` | 430 | 8 | 0 | `EE2E68059BCC3A7CBEFFAB5AA69D66459272D33E40659818F66141145777BC6B` |
| `probes\ML_SECD_SECH.out.txt` | 2,734 | 90（CRLF 90） | 90 | `7298745EDF092191D942D3B4D03C8E16A3C3D333ACF7E58EDC035A8CD4A1064F` |
| `probes\TL_SECD_SECH_BEFORE.out.txt` | 2,599 | 91 | 0 | `B895979DF1AE23804606E81D91352A8DF978EA7DFF6F8EA7C8FA8720004DC9BB` |
| `probes\TL_SECD_SECH_CAND.out.txt` | 2,804 | 93 | 0 | `D755290BB807A4F47AEA454497AE88B80DE6CF1D46D057D15A92CA5F921E0BDE` |
| `probes\CMP_BEFORE.txt` | 2,499 | 89 | 0 | `729CEC44CD7F65601B810E33D57B8667D6C1C5D719B598CEE7B5D59A112CC7DF` |
| `probes\CMP_CAND.txt` | 1,709 | 57 | 0 | `CFE73C32AF74DD879918C2A8C0C4ED23495FE476918FA4C5B296EFBB78B449A8` |
| `probes\ML_SECD_SECH2.out.txt` | 1,460 | 44（CRLF 44） | 44 | `E44CC373FD3471512AEACDA45303F750E80046DFC5C712C06FD0F7B516A75D23` |
| `probes\TL_SECD_SECH2.out.txt` | 1,456 | 45 | 0 | `090C6AEE0100454C5AADFA252272AD6F554EED15240C94526C28F60DDE7BA37B` |
| `probes\CMP_BATCH2.txt` | 564 | 25 | 0 | `F423B89ADC465B8065FE8B4F692B0197AD395443F2DB11ADF3C68378E2CF0598` |
| `probes\TL_CASES3_BEFORE.out.txt` | 556 | 11 | 0 | `5AE55E175A9EA90041A01F97CD37F1EB19EBA32B86070F9896608B19E17AE044` |
| `probes\TL_WHICH.out.txt` | 256 | 6 | 0 | `CA0723010E09EC77518DD8939882A4957F7834BFFA4623BB5D077F741E0AE2D2` |
| `probes\TL_MASK_PROBE.out.txt` | 261 | 11 | 0 | `59602A7446D7426EB7880E0012C8E7B0339AD5ECB2EDC284430A56D5C1A5EFAC` |
| `probes\TL_INDEX_PROBE.out.txt` | 213 | 7 | 0 | `174440CAAA05AAD18A6942ADB6E0C4DD86A0380DE868C84ED17B1B60EFE86F75` |
| `probes\TL_SECH_STEP.out.txt` | 340 | 9 | 0 | `912828C7AAFF73558C0E90B779EE5F8BCC83A138F923D7BAC781161D54C326C6` |
| `probes\DIFF_MANIFEST.txt` | 1,629 | 26 | 0 | `02D6D2DD88A18194C89500AB0464EC2101B72F921FB991419EEBDFEAA19DDEB9` |
| `probes\DIFF_MANIFEST2.txt` | 1,623 | 19 | 0 | `70D81735BCF57F37E2BED6B1F9F8A1940778C5E8698132051E7A9B0C2FA00FF2` |
| `probes\TREE_ELFUN3_PRE.txt` | 106,282 | 1004 | 0 | `D43EF259B1B5646BEC22D3D21C707649F3294A08F394286E20EC07F2045D1DFD` |
| `probes\TREE_ELFUN3.txt` | 106,275 | 1004 | 0 | `1F93158D879F1B4DB71B51C870E5A6DBF66BCBD09AC0B10DB8291979D7D91D86` |
| `probes\DIFF_MANIFEST3.txt` | 5,189 | 76 | 0 | `EAF9F4BD03828225E5E2A5593B0370A7613C41270EA7CCE9D3ED8A6F3E63A4E5` |
| `probes\LEGACY_TOOLBOX_CENSUS.txt` | 3,782 | 51 | 0 | `2876A839A399C39BEFFB346634189445A89D6A32A4A1B39B7751750964700479` |
| `probes\diff_manifest3.cjs` | 8,782 | 167 | 0 | `51F6B2FAA4BEF7CDBA316E9EE2D9F2A83D1FDFF1BBE0B7BFCDDAFDD8E2920DB8` |
| `probes\legacy_toolbox_census.cjs` | 7,146 | 156 | 0 | `29C9FD9E7BC091BDB01730D1D4AD73E56E0AB51821FECA31557174A80FEFA46D` |
| `probes\LEGACY_DIFF_LIST.txt` | 32,307 | 156 | 0 | `8F3C30387E1ECF83E59D627E6B850DF3E7461D1701F0A47A4E83AC06B057B329` |
| `probes\legacy_diff_list.cjs` | 3,637 | 78 | 0 | `CD01C1B68EBD76E2D953C9C610568DE7067897B42829F4360398F7107A3757C7` |

**行数口径**：上述 LF 为原始 0x0A 计数；口径 B（LF + 末字节非 0x0A 时 +1）= LF，因本目录全部文件以 0x0A 结尾（`EOL_LF=true`）。

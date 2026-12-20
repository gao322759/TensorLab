# TL-P0-ELFUN-2 —— L7 反三角/双曲/幂函数 12 函数对齐 R2026a 收口报告

- 任务：`TL-P0-ELFUN-2`（12 函数：`atand cot cotd coth cplxpair csc cscd csch nthroot reallog realpow sec`）
- 执行者：toolbox-lead（L7）
- 时间：2026-12-09 02:57 – 03:5x（UTC+8）
- 受测二进制（**冻结锚**）：`target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe`
  - 180,750,848 B / `C6BAF9809B468271FF43868B8CEC6C66D0B9D068C38F516868F33F310CCDDAAD` / mtime 2026-12-08T14:06:05Z
  - **本批未构建**；`toolbox\**\*.m` 由 `Engine::mount_toolbox()` 运行期 `addpath`，改盘上即生效（elfun-1 已证）。
- 对照真值：MATLAB R2026a `"D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" -batch`

---

## §0 结论摘要

| 项 | 结果 |
|---|---|
| 门禁 `--category elfun`（冻结锚） | **198 passed / 0 failed / 0 timeout / 0 crash / 0 warn / 0 known / 0 skipped** |
| 门禁 `--only-fn`（本批 12 函数） | **90 passed / 0 failed** |
| 改前基线（同一锚、无任何改动） | 192 passed / 0 failed（其中本批 12 函数 84 条全绿——**旧用例没有覆盖到本批发现的缺陷点**） |
| R2026a 真值探针（76 条，跨 3 组） | 改前 **53/76** 一致；改后 **75/76** 一致；唯一残留差异 = 原生 `atan`（L2 缺陷，见 §6） |
| 修复的 L7 缺陷 | **6 个函数 / 6 类缺陷**（见 §2） |
| 新增用例 | **6 条**（boundary 4 / abnormal 2），判别力：**实测级 5 条必红、1 条无判别力（已声明）** |
| 结论 | **GO-WITH-RISK**（L7 侧零 FAIL；风险全部在跨层缺陷与"未验证清单"） |

---

## §1 交付物

### 1.1 改动的实现（L7，`toolbox\ml-elfun\`）

| 文件 | 改前 | 改后 |
|---|---|---|
| `atand.m` | 586 B / LF 15 / `46D69E9C0D9026D59ED3B1AB67F77B25FE83673769F0B2A6027A1B4BCB324C5C` | **1,630 B / LF 41 / CRLF 0 / `73FC69FAD273870DA19CFF3D9FD3E5DB2F242C48F145C760998971E5B903C3DA`** |
| `cotd.m` | 1,391 B / LF 39 / `5C023A7D5206AE125D80A10B0E465CDCD3F55ED2B5D406D838E08B56623381AF` | **1,834 B / LF 49 / CRLF 0 / `99BB200FDAED11449A3CB47332729DB2BB825C58003EF04778C5C978FABD0579`** |
| `cscd.m` | 1,173 B / LF 36 / `A04E88E2E5D26ACD8A3027613CC91BAD110C1FE7475C850526306F7671B1864C` | **1,804 B / LF 50 / CRLF 0 / `16FBAD01218E4B150A8FEE1D54931C1F8FFE8F1BCAA0C10F42369A464AD57555`** |
| `coth.m` | 472 B / LF 14 / `AF8A5989C09F87B599ACB06C970931B3F7CA03710078724CF745AC0E1079B9E7` | **1,002 B / LF 27 / CRLF 0 / `E30DCF0E8871B4588CAE7A43F7B6A5F45B6BA85FB14C372E4F4666F59F5A0942`** |
| `reallog.m` | 983 B / LF 27 / `6B8B01618068DCF84796E851D24F39C48E2C6B7FB98640602CCF928F62D6B51C` | **1,251 B / LF 30 / CRLF 0 / `5CA1EE5A57D9A2AC1F79A9941B649101D2F3CB3C583C6B70502D74EDDB57B3DA`** |
| `realpow.m` | 1,263 B / LF 40 / `0440A1EE2AD3721F4EF5A3B42F692583C159C14B5686AD89C2F07AEAA4726B0D` | **1,735 B / LF 47 / CRLF 0 / `071F8FFD55681C5F0F18E14A56559C9542981879E9A016AD1D09F99D7F197EE1`** |

- 改前字节**已存档**（非自述，可复现）：`docs\review\2026-12-09-p0-elfun-2\before\{atand,cotd,cscd,coth,reallog,realpow}.m`，三元组见 `probes\TRIPLES.txt:7-12`。
- 全部 6 个文件：LF 行尾、末字节 0x0A、**CRLF=0**（口径 B 行数 = LF 数）。
- 未改动：`cot cplxpair csc csch nthroot sec` 六个函数本轮**无缺陷、无改动**（探针全绿）。

### 1.2 用例（`tests\toolbox_cases\elfun.json`）

- 本批前：15,893 B / LF 547 / `62F5B09FD242A6A7F11F7265D1A110D97363025E91251091FCB155F5D81CD31A`（elfun-1 结单值，转引本组台账）
- 本批后：**18,677 B / LF 553 / CRLF 0 / `4F9C981C03DDDE60A97D51A0B5378D6629A907EE237298587E6D2812351A9D33`**
  - 演进：15,893 B（elfun-1 结单，转引）→ 18,534 B / `24D0B8FC…C31F`（本批新增 6 条用例 + 6 个 note）→ **18,677 B / `4F9C981C…9D33`**（最后一次改动：给 `reallog([1 2i])` 这条**守门用例**在原用例字符串上落标注，见 §5）。
- 新增 6 条（每函数保持 3 normal / 2 boundary / 2 abnormal 的**原有配额不变**，新增条挂到 boundary / abnormal）：

| 函数 | 桶 | 新增断言 | R2026a 期望 |
|---|---|---|---|
| `atand` | boundary | `y=[sign(real(atand(1i))) real(atand(2i)) imag(atand(2i)) real(atand(-2i)) imag(atand(-2i))];` | `[0 -90 31.472923730945382 90 -31.472923730945382]` |
| `cotd` | boundary | `y=[sign(cotd(-180)) sign(cotd(180)) sign(cotd(-1*0)) sign(cotd(-360))];` | `[1 -1 -1 -1]` |
| `coth` | boundary | `y=[coth(1000) coth(-1000) coth(1e3+1i) sign(coth(Inf))];` | `[1 -1 1 1]` |
| `cscd` | boundary | `y=[sign(cscd(-180)) sign(cscd(180)) sign(cscd(-360)) sign(cscd(360))];` | `[-1 1 -1 1]` |
| `reallog` | abnormal | `y=reallog([1 2i]);` | 两侧都必须拒绝（**不绑 identifier**） |
| `realpow` | abnormal | `y=realpow([1i 2],[1 2]);` | 两侧都必须拒绝（**不绑 identifier**） |

- 6 个函数的 `note` 已逐条补写：改前/改后行为差异、判别力级别、极点为何用 `sign()`/`sign(real())` **有限投影**而不是把采样点挪开。

### 1.3 证据目录 `docs\review\2026-12-09-p0-elfun-2\probes\`

生成器：`gen_elfun2_truth.cjs`（首组 49 条）、`gen_elfun2_prims2.cjs`（16）、`gen_elfun2_prims3.cjs`（11）、`gen_elfun2_prims4.cjs`（6 补验）、`gen_elfun2_all.cjs`（合并 76 条，出 ML / 主树 / 候选三版脚本）、`gen_cases6.cjs`（6 条新用例的取值脚本）、`gen_sind_sign.cjs`（根因取证）、`mkbefore.cjs`（生成"改前字节"版探针）；比对器 `cmp2.cjs`（通用，`node cmp2.cjs <ML> <TL>`）；三元组工具 `triple.cjs`。

---

## §2 缺陷与修复（6 项，逐项）

> 判定依据一律为 raw 文件，逐条可查；本报告所有"改前值"来自 `before\` 副本 **addpath 前置真跑**（实测级），不是推算。

### D-2.1 `atand`：虚轴上 `atand(±1i)` 实部 NaN、`atand(±ki)` (k>1) 实部符号反

- 现象（raw `TL_ELFUN2_ALL_BEFORE.out.txt`）：
  - `a04 atand(1i)`：ML `RE=0 IM=Inf`；改前 TL `RE=NaN IM=Inf`。
  - `m02 [atand(2i), atand(-2i)]`：ML `RE=[-90 90]`；改前 TL `RE=[90 -90]`（虚部两侧一致）。
- 根因（两段，均为**跨层**）：
  1. 实现是 `y = atan(x) .* (180/pi)`。`atan(1i)` 的虚部是 `Inf`，复数乘法展开时交叉项 `Inf*0` 得 `NaN`，把实部 0 污染成 NaN（IEEE 语义，不是 TL 特例）。⇒ 属实现写法问题，**L7 可修**。
  2. `atan(2i)` 实部符号：内核 `atan` 在纯虚轴 `|Im z|>1` 取到另一侧分支（raw `m16`：ML `atan(2i)=-90`°，TL `+90`°；`atan(±1i)` 两侧都是 `0`）。⇒ **内核 L2 缺陷**，与 elfun-1 已登记 D2（`atan(2i)` 实部符号反）**同一缺陷**。
- 改法（`atand.m`）：实部/虚部分别缩放 `complex(real(a)*(180/pi), imag(a)*(180/pi))`；对纯虚且 `|x|>1` 的元素把实部 `-180*sign(imag(x))` 补回——写进注释并**明确标注"临时绕行·非根治"**，根治在 L2。
- 改后（`TL_ELFUN2_ALL_AFTER.out.txt`）：`a04 RE=0 IM=Inf` ✓、`m02 RE=[-90 90]` ✓、`m01/m09` 全对；一般复数 `1+2i`、`3+1i` 两侧一致（`ML_PRIMS4/TL_PRIMS4` r02/r03）⇒ 绕行条件 `real(x)==0` 没有误伤。

### D-2.2 `coth`：`|real(x)| ≳ 710` 与 `x=±Inf` 返回 NaN（应 ±1）

- 现象：`d03 [coth(Inf), coth(-Inf)]` ML `[1 -1]`；改前 TL `[NaN NaN]`。`m07 coth(±1000)`、`n04 coth(±1000+1i)`（ML `[1 -1]`，TL `[NaN NaN]` / `NaN+NaN i`）同病。
- 根因：实现 `cosh(x)./sinh(x)`；`cosh/sinh` 在 `|real|>~710` 双双溢出为 `Inf`，`Inf/Inf=NaN`。属**实现写法**（L7）。
- 改法（`coth.m`）：算完商后对 `isnan(real(y)) & ~isnan(real(x))` 的元素恢复极限 `sign(real(x))`（复数保持 `+0i` 虚部）；输入本就是 NaN 的元素不动。
- 改后：`d03 [1 -1]` ✓、`m07/m08/n04` ✓；边界 `coth(±709/±710)` 两侧都是 `±1`（r04）✓；`coth(20/700)`、`coth(1+1i)` 无回归 ✓。

### D-2.3 `cotd`：极点符号（`cotd(-180)`、`cotd(-0)`、`cotd(-360)`）

- 现象（`n01/n03/m15`）：ML `cotd(-180)=+Inf`、`cotd(-0)=-Inf`、`cotd(-360)=-Inf`、`cotd(-540)=+Inf`；改前 TL 分别是 `-Inf / +Inf / -Inf / -Inf`（三个极点符号错）。
- 根因：`cotd(n*180) = COSD(n*180)/SIND(n*180)`，极点符号 = `(-1)^n ÷ sign(SIND 的零)`，而 R2026a 的 `SIND` 在 180 整数倍返回**有符号零且符号跟随输入**（`1/sind(-180) = -Inf`）；内核 `sind` 不保号（`1/sind(-180)=+Inf`），且 `cotd` 的角度折叠把输入符号也丢了。前半属**L2**（见 §6），后半属 L7 实现。
- 改法（`cotd.m`）：`r==0` 分支直接由 `cosd(xk)` 与 `x` 的符号组装极点值（`(xk<0) || ((xk==0) && (1/xk)<0)` 判负侧），不再依赖 `sind` 的零符号。
- 改后：`c01/m15/n01/n03` 全对 ✓；近极点 `cotd(180-1e-9)`、`cotd(-180+1e-9)` 两侧一致（r06）✓。

### D-2.4 `cscd`：极点符号（`cscd(-180)`、`cscd(-360)`）

- 现象（`n10`）：ML `[cscd(-180) cscd(180) cscd(-360) cscd(360)] = [-Inf Inf -Inf Inf]`；改前 TL 全 `+Inf`。
- 根因：同 D-2.3——极点符号 = `1/SIND` 的零符号 = 输入符号；实现里 `mod(xk,360)` + 折叠把 `x` 的符号丢了，内核 `sind` 又不保号。
- 改法（`cscd.m`）：`mod(xk,180)==0` 时直接按 `sign(x)`（含 `-0` 判负）组装 `±Inf`。
- 改后：`g01/m14/n10` 全对 ✓；近极点 `cscd(-180+1e-9)` 一致（r06）✓。
- 注：`cscd` 原有 note 里"极点不能进对比用例（Inf−Inf=NaN），故 normal-2 用 150"这条**仍然成立且未改动**——本轮没有把任何采样点从极点挪开，而是改用 `sign()` 有限投影断言极点符号。

### D-2.5 `reallog`：错误 identifier 与 R2026a 不一致

- 现象：`j04 reallog(-1)`：ML `MATLAB:reallog:complexResult`；改前 TL `MATLAB:reallog:negativeInput`。`m10/n08 reallog(1i)`：ML `MATLAB:validators:mustBeReal`；改前 TL `MATLAB:reallog:complexInput`。
- 改法（`reallog.m`）：identifier 对齐为 `MATLAB:validators:mustBeReal` / `MATLAB:reallog:complexResult`；msg 仍为本项目自写英文（不抄 MathWorks 中文消息）。
- 改后：`j04/m10/n08` identifier 三处全对齐 ✓（raw `TL_ELFUN2_ALL_AFTER.out.txt`）。

### D-2.6 `realpow`：复数入参**静默返回复数值** + 两处 identifier 不一致

- 现象：
  - `m11 realpow(1i,2)`、`n06 realpow(2,1i)`、`n07 realpow(1i,2)`：ML 报 `MATLAB:validators:mustBeReal`；改前 TL **不报错**，直接返回复数（`RE=-1 IM=1.22e-16` 等）。这是**行为级缺陷**，不只是 identifier。
  - `k03/k05 realpow(-2,0.5)`、`realpow(-8,1/3)`：ML `MATLAB:realpow:complexResult`；改前 TL `MATLAB:realpow:negativeBaseNonInteger`。
  - 补验发现 `r01 realpow([2 3],[1 2 3])`：ML `MATLAB:sizeDimensionsMustMatch`；改前 TL `MATLAB:sizeMismatch`。
- 改法（`realpow.m`）：补 `~isreal(x) || ~isreal(p)` → `MATLAB:validators:mustBeReal`；负底非整数指数 → `MATLAB:realpow:complexResult`；尺寸不匹配 → `MATLAB:sizeDimensionsMustMatch`（`grep` 确认全 `toolbox/` 只有本文件用过 `MATLAB:sizeMismatch`，改动无外溢）。
- 改后：`k03/k05/m11/n06/n07/r01` 全对齐 ✓。

---

## §3 探针体系与结果

- 76 条探针（3 组）覆盖：`±0`、极点（`0/90/180/±180/360/±360/540/±540`）、`±Inf`、虚轴（`1i/2i/3i/1.5i/0.5i` 及负侧）、一般复数（`1±1i`、`1+2i`、`3+1i`、`1000±1i`）、溢出边界（`700/709/710/1000`）、`reallog/realpow` 的复数入参与负底、`cplxpair` 排序、`nthroot` 奇偶根。
- 比对器 `cmp2.cjs` 口径：值探针 real/imag 分别比（相对 1e-9 / 绝对 1e-10；`±Inf`/`NaN` 要求严格相等）；错误探针比 `ERRID`。
  - **实现说明（诚实登记）**：`cmp2.cjs` 首版正则 `-?(\d…)|Inf` 会把 `-Inf` 解析成 `+Inf`，导致 `cotd/cscd` 极点类差异被掩盖；已修正为 `-?Inf`/`-?NaN` 并**重跑全部比对**（修正前的比对结果作废，修正后结论见下）。

| 对照对象 | 一致 / 总数 | 差异 |
|---|---|---|
| 改前字节（`before\` + addpath，`WHICH` 已证生效） | **53 / 76** | 23 条（a04 c01 d03 g01 j04 k03 k05 m01 m02 m07 m08 m10 m11 m15 m16 n01 n03 n04 n06 n07 n08 n09 n10） |
| 改后主树（`WHICH` 指回 `toolbox\ml-elfun\`） | **75 / 76** | 1 条：**m16 = 原生 `atan`**（L2 缺陷，不在 L7 可修范围） |

- 改后 `m16` 明细：`[atan(1i) atan(-1i) atan(2i) atan(-2i)]` → ML `RE=[0 0 -1.5708 1.5708]`；TL `RE=[0 0 1.5708 -1.5708]`，虚部两侧完全一致 ⇒ 纯 L2 分支符号问题，**L7 已在 `atand` 内绕行，但 `atan` 本身不允许我改**（`tl-kernel` 属 numeric-core-lead）。

---

## §4 用例与门禁

### 4.1 改前基线（不做任何改动，同一冻结锚）

```
node tests\toolbox_compare.mjs --category elfun --timeout 60 --tensorlab <锚>
=> 192 passed, 0 failed, 0 timeout, 0 crash, 0 warn, 0 known, 0 known-case, 0 skipped
```
raw：`probes\TL_ELFUN2_BASELINE_192.out.txt`（1,673 B / LF 32 / CRLF 0 / `0ED6DB1AD1670EF36117D3B66CEDC060D6E7D195B50956F220AE1DF4725037C7`）

> 关键事实：改前 192 条**全绿**，说明本批 6 个缺陷点**完全没有被用例覆盖**——"绿"不等于"对"，这也是本批要加尺子的原因。

### 4.2 改后门禁（冻结锚，落地 6 个 `.m` + 6 条新用例之后）

```
[全类] 198 passed, 0 failed, 0 timeout, 0 crash, 0 warn, 0 known, 0 known-case, 0 skipped
[12 函数] 90 passed, 0 failed, 0 timeout, 0 crash, 0 warn, 0 known, 0 known-case, 0 skipped
```
- `probes\TL_ELFUN2_FINAL_FULL.out.txt`：1,674 B / LF 32 / CRLF 0 / `DA83D8F54CC8AF69568A7CED8C592F35FCE3508700C3DD2FE5421783642C2829`
- `probes\TL_ELFUN2_FINAL_12FN.out.txt`：946 B / LF 18 / CRLF 0 / `AF9EAF20B5FDF9E82508856BF9F18F8C69AE38F73D4609DE7808E8379C5FFC84`
- 用例账：192（改前）+ 6（新增）= **198**；本批 12 函数 84 → **90**；elfun 全域 26 函数。
- **五分类零新增 FAIL**：改前/改后两次全类跑的 failed / timeout / crash / warn / known / skipped 全部为 0，无一条既有用例因本轮改动转红或降级。
- 门禁 raw 头部含逐函数进度行（26 行）与桶计数行；所用 exe 三元组见本报告页首——**注意：该锚是本批唯一受测二进制，不是"最终验收基座"，`TL-FINAL-REGATE` 需在最终基座上重跑。**

### 4.3 树指纹 `T_ELFUN2`（本轮 198/0 对应的树）

> **上面这两份 198/0 与 90/0 对应的是树 `T_ELFUN2`**，不是"某棵树"。

| 项 | 值 |
|---|---|
| 采集时间（UTC+8） | 2026-12-09 03:2x（门禁两跑之后立即采集，其间 `.m` 无改动） |
| 扫描根 | `F:\软件开发\TensorLab\toolbox\**\*.m`（即 `Engine::mount_toolbox()` 运行期逐目录 `addpath` 的那棵树） |
| **`.m` 总数** | **529** |
| **分目录计数** | **285 个目录**（逐目录计数见 `probes\TREE_ELFUN2.txt` 头部；本批 6 个文件全在 `toolbox/ml-elfun/`） |
| **manifest digest** | **`AC9819ED94EF64FD77DA3B733E4B30EB9B1120C0EA8463FEE26B1C99B8FF0C1D`**（`relpath\tbytes\tsha256` 按 relpath 升序、`\n` 连接后取 sha256） |
| 清单文件 | `probes\TREE_ELFUN2.txt`：**64,320 B / LF 827 / CRLF 0 / `029D68D565D5878B04FECABDE643E97EEC7CC93815DBFECE504C8CA108B56582`**（含 529 行完整清单） |
| 复算命令 | `node docs/review/2026-12-09-p0-elfun-2/probes/tree_digest.cjs T_ELFUN2 <out>` |

- 树内含本批 6 个改动文件，与 §1.1 三元组逐一对齐（已核）：`atand 1630/73FC69FA…`、`cotd 1834/99BB200F…`、`cscd 1804/16FBAD01…`、`coth 1002/E30DCF0E…`、`reallog 1251/5CA1EE5A…`、`realpow 1735/071F8FFD…`。
- **基座口径（写死）**：本批证据是「**旧 exe（`C6BAF980…`）+ 新 `.m`**」的组合——`.m` 由运行期 `addpath` 从磁盘读，纯数值族不依赖新 Rust 行为，故组合成立；但它**不是本轮最终验收基座**，`TL-FINAL-REGATE` 必须在最终基座上重跑 198 条并复核 §9.2。

### 4.4 与 runtime `T0` 的 427 差额对账（口径统一，已核）

> Leader 指出：我的 `T_ELFUN2` = **529 个 `.m`**，runtime 的 `T0(03:11)` = **956 个 `.m`**，同一时刻同一棵树差 427，必有一份扫描范围不同。**该判断成立，原因是扫描根不同，不是数据不同。**以下三项为实测，raw 见 `probes\CENSUS_M.txt`。

**(a) 双方扫描根**

| 指纹 | 扫描根 | `.m` 数 |
|---|---|---|
| `T_ELFUN2`（§4.3） | `F:\软件开发\TensorLab\toolbox\` 全递归 | **529** |
| runtime `T0(03:11)` | `F:\软件开发\TensorLab\` 全递归，剪掉四个目录 | **956** |

**(b) 排除规则**

- `T_ELFUN2`：**只扫 `toolbox\`**，等价于排除项目根下 `toolbox\` 之外的一切。
- runtime `T0`：排除 `target/`、`.tmp/`、`docs/review/`、`third_party/`（本轮实测另需 `.git/`、`node_modules/` 各 0 个 `.m`，有无都不影响数）。
- **我按 (b) 复算了一遍项目全量，得 956，与 runtime 完全一致** ⇒ 两份数的差**全部来自扫描根**，无数据争议。

**(c) 427 的逐类归属**（`scoped` 内、`toolbox/` 外的全部 `.m`）

| 目录 | 个 | 说明 |
|---|---|---|
| `dist/tensorlab-0.3.0-windows-x64/` | 117 | 打包产物里的 `.m` 副本 |
| `dist/tensorlab-0.2.1-windows-x64/` | 114 | 同上（旧版） |
| `frozen/v0.2.0/` | 111 | 冻结快照 |
| `frozen/v0.1.0/` | 5 | 冻结快照 |
| `tests/sicpvt/` | 38 | 测试用 `.m` |
| `tests/sickh/` | 23 | 测试用 `.m` |
| `demos/` | 10 | demo 脚本 |
| `repro/`（3 个子目录） | 5 | 最小复现 |
| `.agents/backup/` | 3 | 备份 |
| `bench/matlab_bench.m` | 1 | 基准脚本 |
| **合计** | **427** | 117+114+111+5+38+23+10+5+3+1 = 427 ✓ |

排除掉的（未进 956）：`target/` 4720、`.tmp/` 1359、`docs/review/` 605、`third_party/` 1，合计 6685；7641 − 6685 = 956 ✓（全量 7641 为不过滤总数）。

**(d) 另发现一处纯口径差异（必须声明，否则同一个 529 会有两个 digest）**

同一批 529 个文件，**排序键不同 ⇒ digest 不同**，但**文件集合与内容完全相同**：

| 排序键 | `toolbox` 529 文件 digest |
|---|---|
| 绝对路径串（含 `\` 分隔符，`tree_digest.cjs` 原口径，即 §4.3 记录的 `T_ELFUN2`） | `AC9819ED94EF64FD77DA3B733E4B30EB9B1120C0EA8463FEE26B1C99B8FF0C1D` |
| 相对路径（正斜杠，ASCII 升序，`tree_digest2.cjs` 新口径） | `162ACAFA16070F3818CC9AEC04E52AF20635FF51D673E5FAE2B4A670BEED2FEE` |

- 分歧机理（实测定位）：`\` 是 0x5C、`/` 是 0x2F，而 `2` 是 0x32 ⇒ `...\islocalmax2\` 与 `...\islocalmax\` 的先后在两种键下相反（首个分歧位 index=270，见 `probes\VERIFY_DIGEST_ORDER.txt`）。
- 结论：`SAME_ORDER=false`、`SAME_FILESET=true`。**两值可互相推导，前提是申报排序键。**

**(e) 本轮起统一口径（`T_ELFUN3` 及后续批次沿用，不再更换）**

```
node docs/review/2026-12-09-p0-elfun-2/probes/tree_digest2.cjs <T_NAME> <out>
扫描根：项目根全递归；排除：target/ .tmp/ docs/review/ third_party/ .git/ node_modules/
排序键：相对路径（正斜杠）ASCII 升序；行 = relpath \t bytes \t sha256(upper)
digest = sha256(行以 \n 连接 + 末尾 \n)
```
一次采集同时给 **scoped（全项目）** 与 **toolbox 子集** 两个 digest，前者与 runtime `T0`/将来 `T_FMT` 对齐，后者与 `T_ELFUNx` 对齐。

**`T_ELFUN2` 按新口径的等价补录**（`probes\TREE_ELFUN2_CANON.txt`）：scoped **956** 个 `.m` / **350** 个目录 / digest **`C7F259121ED5AA3958114BACEBD78FFA2341F99AF1282FFED235612DFF476B4E`**；toolbox 子集 **529** / **285** / **`162ACAFA16070F3818CC9AEC04E52AF20635FF51D673E5FAE2B4A670BEED2FEE`**。§4.3 的 `AC9819ED…` 继续有效，仅在申报「排序键 = 绝对路径串」时成立。

---

## §5 判别力（D6 三级制）

**本批判别力等级 = 实测级**（改前字节 `before\` 副本 addpath 前置真跑，`WHICH` 输出指向 `...\2026-12-09-p0-elfun-2\before\*.m` 已随 raw 存档）。这比 elfun-1 的"变异体级"高一级，因为本轮**改前字节完整在位**。

6 条新增用例逐条取证（`probes\ML_CASES6.out.txt` / `TL_CASES6_AFTER.out.txt` / `TL_CASES6_BEFORE.out.txt`）：

| 用例 | ML 真值 | 改前 TL | 改后 TL | 判别力 |
|---|---|---|---|---|
| `c_atand` | `[0 -90 31.472923730945382 90 -31.472923730945382]` | `[NaN 90 … -90 …]` | 与 ML 一致 | **必红（实测级）** |
| `c_cotd` | `[1 -1 -1 -1]` | `[-1 -1 1 1]` | 一致 | **必红（实测级）** |
| `c_coth` | `[1 -1 1 1]` | `[NaN NaN NaN NaN]`（imag 第 3 位 NaN） | 一致 | **必红（实测级）** |
| `c_cscd` | `[-1 1 -1 1]` | `[1 1 1 1]` | 一致 | **必红（实测级）** |
| `c_realpow` | 报 `mustBeReal` | **不报错，返回 `[6.12e-17 4]`** | 报 `mustBeReal` | **必红（实测级）** |
| `c_reallog` | 报 `mustBeReal` | 报错但 identifier 为 `reallog:complexInput` | 报 `mustBeReal` | **守门用例·非判别**（改前改后同绿，仅防回归） |

- `c_reallog` 为什么**不算必红**：本批异常用例按陷阱①**不绑 identifier**（只要求"两侧都拒绝"），改前 TL 也会拒绝，因此该条在改前**同样是绿的**。它的 identifier 差异只有探针级证据（`m10/n08`，实测级 raw），**不得**计入"用例已判红"。
  - **落字处置（按 Leader 03:22 要求，二选一取"标守门"）**：`elfun.json` 里该用例字符串已就地标注 `% 守门用例·非判别用例（改前改后同绿，仅防回归；不计入判别用例条数，identifier 差异只在探针级取证）`，函数 `note` 同步写明。选"标守门"而非"改成有判别力"的理由：要让它变红只能把 identifier 写进期望（绑 id），这与陷阱①正面冲突；而值投影不可能有判别力（ML 侧是报错态，没有可比的数值）。故保留该条为**回归守门**、明确不计入判别条数。
  - 全批口径：**新增 6 条中 5 条是判别用例（实测级必红），1 条是守门用例（非判别）；判别条数记 5，不记 6。**
- 结论口径：**5 条新增用例实测级必红；1 条为守门用例（非判别、不计入判别条数）；另有 3 处 identifier 差异仅探针级判红。** 不声称"6 条全部必红"。

---

## §6 跨层缺陷登记（**只登记，不跨层修**）

### 6.1 新发现：内核 `SIND`（以及 `COSD` 之外的同族角度函数）在 180 整数倍处**不保号**

- 建议归属层：**L2（tl-kernel 数值内核，numeric-core-lead）**。
- 判定依据（raw：`probes\ML_SIND_SIGN.out.txt` vs `TL_SIND_SIGN.out.txt`）：

| 探针 | MATLAB R2026a | TL（本批实测） |
|---|---|---|
| `q01 [sind(180), sind(-180), 1/sind(180), 1/sind(-180)]` | `[0 0 Inf -Inf]` | `[0 0 Inf Inf]` |
| `q02 [sind(360), sind(-360), 1/sind(360), 1/sind(-360)]` | `[0 0 Inf -Inf]` | `[0 0 Inf Inf]` |
| `q05 [sind(0), sind(-1*0), 1/sind(0), 1/sind(-1*0)]` | `[0 0 Inf -Inf]` | `[0 0 Inf Inf]` |
| `q03 [cosd(180), cosd(-180), cosd(360), cosd(-360)]` | `[-1 -1 1 1]` | `[-1 -1 1 1]`（一致，故只限 `sind`） |
| `q04 [1/(0), 1/(-1*0)]` | `[Inf -Inf]` | `[Inf -Inf]`（一致，说明内核保号机制本身在，是 `sind` 没走它） |

- 依据链：`sind.m/cosd.m` **不在** `toolbox\`（本组盘点确认 `toolbox\ml-elfun\` 无这两个文件），属内核内置 ⇒ 层判定无歧义；`1/(-1*0)` 保号正常而 `1/sind(-180)` 不保号 ⇒ 问题在 `sind` 的归约，不在除法。
- 影响面：所有"度制 + 分母含 `sind`/`tand`"的函数（本轮 `cotd`、`cscd` 已绕行；`secd`、`tand` 等度制族需复查）。
- L7 侧现状：`cotd`、`cscd` 已在函数内自行组装极点值（**临时绕行·非根治**，注释已写明）。
- **已开单**：`TL-L2-SIND-SIGN-PRESERVE`（numeric-core-lead，`depends_on` K13）。
- **L7 的接续义务（Leader 03:22 在验收里加的，不许既不判也不写）**：该单修复后，必须判定 `cotd`/`cscd` 的「临时绕行」**能不能撤**——
  - 能撤 ⇒ 撤掉后**重跑全类门禁**，给新数字（并更新 `T_*` 树指纹与三元组）；
  - 不能撤 ⇒ 在 `docs\review\2026-12-10-*`（或该单报告）里**写清不能撤的具体理由**。
  - 在 `sind` 修好之前，`cotd.m` / `cscd.m` 里那两句「临时绕行·非根治」注释**必须保留，不许现在删**。

### 6.2 既有：内核 `atan` 在纯虚轴 `|Im|>1` 分支取反（elfun-1 已登记 D2）

- 建议归属层：**L2**。判定依据：raw `m16`（`atan(2i)`：ML `-90`°、TL `+90`°；`atan(±1i)` 两侧一致）——只影响纯虚且 `|Im|>1`，与 elfun-1 的 `atan(2i)`/D2 完全同一现象。
- L7 侧现状：`atand` 已绕行（实部 `-180*sign(imag(x))`），**`atan` 本身未动**。

### 6.3 与本批无关但影响口径的既有裁决项

- `Inf`/`NaN` 进不了对拍口径（`maxError = hypot(re差,im差)`，`Inf−Inf=NaN ⇒ FAIL`）⇒ 本批所有极点一律用 `sign()` / `sign(real())` **有限投影**断言，**没有**改动 `maxError` 或比对口径（仍在等裁决项 ④⑦）。

---

## §7 风险与阻塞

| # | 风险 | 影响 | 建议 |
|---|---|---|---|
| R1 | 内核 `sind` 不保号（§6.1，已开 `TL-L2-SIND-SIGN-PRESERVE`） | 度制族函数极点符号类缺陷会反复出现，L7 每个函数都要各写一遍绕行 | 归 L2 修 `sind` 归约；L7 绕行保留到 L2 修完，修完必须判定「绕行能否撤」并落字（§6.1） |
| R2 | `atan` 虚轴分支符号（§6.2） | 同上，`atand` 已绕行，但任何新用 `atan` 的 L7 函数都会踩 | 归 L2 |
| R3 | `reallog`/`realpow` 的 identifier 对齐属"L7 自写 id 去贴合 MATLAB 内建 id" | 后续新增函数若沿用旧命名会再次分叉 | 建议 platform 在 K 号库里固化一张"identifier 对齐表"（本批已对齐 6 个 id） |
| R4 | 门禁 raw 用的是本轮冻结锚 | 不是最终验收基座 | `TL-FINAL-REGATE` 换最终基座重跑 198 条，并复核 §9.2 未验证项 |
| R5 | 单精度 `single` 全族未覆盖 | 本轮所有探针/用例均为 `double` | 建议后续批次统一补 `single` 维度 |

**阻塞**：无（本批全部工作在 L7 内自查自证完成）。

---

## §8 两条陷阱的执行说明（Leader 明示项）

1. **异常用例不绑 identifier**：本批 2 条新增 abnormal（`reallog([1 2i])`、`realpow([1i 2],[1 2])`）只要求"两侧都拒绝"，**没有**把 `runmat`/`MATLAB` 的参数个数或 validators identifier 写进期望。生产代码内的 `MATLAB:validators:mustBeReal` 等是**我们自己 `.m` 抛出的 id**（不是内核 arity 报错），因此不受 `TL-L5-ARGC-IDENTIFIER-FAMILY` 约束；但用例层面仍不绑，避免把两件事混在一起。
2. **`Inf`/`NaN` 作期望值进不了对拍口径**：本轮凡遇极点/无穷，断言一律写成**有限投影**：
   - `cotd/cscd` 极点 → `sign(...)`；
   - `atand(1i)` 的 `0+Inf i` → 只断言 `sign(real(...))`；
   - `coth(±Inf)` → `sign(coth(Inf))`、`coth(±1000)` 本身已是有界的 `±1`，可直接比。
   **没有为"能比"把采样点从极点挪开**（`elfun.json` 里 `cscd` 那条"normal-2 用 150 代替 180"是 elfun-1 的**已声明**既有取舍，本轮原样保留、未扩大）。

---

## §9 证据清单与未验证项

### 9.1 关键 raw 三元组（完整清单见 `probes\TRIPLES.txt`）

| 文件 | bytes | LF | CRLF | sha256 |
|---|---|---|---|---|
| `ML_ELFUN2_ALL.out.txt` | 3,521 | 76 | **76** | `81B903B68972E4D3B39C01845A8AEADEE2AD6B9BD98C03FC1935C0B037DEDD34` |
| `TL_ELFUN2_ALL_AFTER.out.txt` | 3,523 | 77 | 0 | `C7F25B8AEB98C2AEDEC15A0A29A53114C29E06C5E922D40093F4C7FB75099985` |
| `TL_ELFUN2_ALL_BEFORE.out.txt` | 4,045 | 83 | 0 | `B66760DB473043FC9B22A211DE400B6F420A5D7FA4B43EEA2F416C41FFCB8539` |
| `ML_CASES6.out.txt` | 391 | 6 | **6** | `6F4E4BB36BF7E4C018BCA5D454DD5D1C154DF4B26C7EF77E32F6005307D7AA45` |
| `TL_CASES6_AFTER.out.txt` | 397 | 7 | 0 | `6E93B836AB96A5091B4DB7EEAE81D5289F5DA59D84035CA55BF20B2B9E9DC6AA` |
| `TL_CASES6_BEFORE.out.txt` | 440 | 8 | 0 | `F0A3BA5CE393E336CD748B95A1C1D4C70DE6A4838A3DC8419E3AEA381B8D2216` |
| `ML_SIND_SIGN.out.txt` | 169 | 5 | **5** | `C9128026F56C09A5EAA7FFDB92242B3862511528823C185CCBB5EF391CE6D8CA` |
| `TL_SIND_SIGN.out.txt` | 174 | 6 | 0 | `79C72CFFBC9845C85599FEA3E88B70F00AAF40E46627466E6B75507D146B6899` |
| `ML_PRIMS4.out.txt` | 342 | 6 | **6** | `675DB5A59D048A98050BB00A46CC5CF34C94DB49D47F054CB72597DAEA629F7F` |
| `TL_PRIMS4.out.txt` | 341 | 7 | 0 | `95AE4B6737D65B3262A140A7A18A3DD351969D025A0F8D307B9AA218D0D0818F` |

- 跨两侧（MATLAB vs TL）**只比归一化字段值**，不比原始字节：MATLAB 侧 raw 由 cmd 重定向产生 **CRLF**，TL 侧为 LF 且多一行 `[VM n ms]`（每轮变化，比对器已跳过）。跨版本（本批改前/改后）同侧则只比 bytes + sha256。

### 9.2 未验证清单（**推断级，不得当已验**）

1. `cotd`/`cscd` 极点符号规则 `(-1)^n ÷ sign(x)` 只在 `n ∈ {0,±1,±2,±3}`（`0/±180/±360/±540`）实测；`|n| ≥ 4`（`720/±720/900`…）未逐点实测，规则由 `sind` 周期 + 符号零推导。
2. `coth` 溢出恢复只在 `±20/±700/±709/±710/±1000/±Inf` 与 `1000±1i` 实测；`1e2–7e2` 区间未密扫（推断：该区间 `cosh/sinh` 均不溢出，无需恢复）。
3. `coth(Inf ± 1i)`、`coth(-Inf+1i)` 等"虚部非零且实部无穷"未实测。
4. `reallog`/`realpow` 的 `single` 入参、`realpow` 的广播（`1×n` 与 `n×1`）未实测。
5. `atand` 对 `|Im|>1` 且 `real≠0` 只验 `1+2i`、`3+1i` 两点（结论：绕行条件 `real(x)==0` 不误伤），未做区间密扫。
6. 内核 `SIND` 缺陷对 `secd`、`tand`、`atand` 等度制族的连带影响未逐函数评估（本批只处理了 `cotd`/`cscd`）。
7. 本批未做任何变异体（不需要：改前字节在位，判别力直接到实测级）。

### 9.3 与 elfun-1 的边界

- `tests\toolbox_cases\elfun.json` 中 elfun-1 的 94 条与 9 个 `.m` 的 ±0 修复**未改动、未回退**；本轮新增 6 条独立追加，改写只发生在 6 个函数的 `note` 字段与本批 6 个 `.m`。
- `docs\gaps.md` **未改动**（platform 单一写入者）；§6 的两条跨层缺陷供 platform 登记。

---

## §10 结论

**GO-WITH-RISK**

- L7 侧：12 函数探针 75/76（唯一差异为 L2 的 `atan`）、门禁 `--category elfun` **198/0**、`--only-fn` 12 函数 **90/0**，全部可在冻结锚上复现。
- 风险全部落在**跨层缺陷**（内核 `sind` 不保号、内核 `atan` 虚轴符号）与 §9.2 的**推断级未验证项**，均已按"建议归属层 + 判定依据 + raw 三元组"登记，未做任何跨层修改。
- 判别力口径严格按三级制表述：5 条实测级必红、1 条无判别力、3 处 identifier 差异仅探针级判红。

# TL-CONVN-ABNORMAL6：convn 非法 SHAPE 静默返回 full（含 runner 度量盲区判定）

> **superseded 注记（2026-12-07 18:5x 追加，正文不改写）**：本文引用的尺子 sha **`DDE14800` 已过期**（runner 于 2026-12-07 18:4x 按用户裁决 A 加 `matlab:false` 短路），现行 = **`97640FDA208B8F3C4CB9941DB77EBD8498D37121F74D87E9B3943BC594ED41B1`（51,451 B / 964 行 口径 B）**。本文点名的 `:713-717` abnormal 分支**本次未漂移**（仍自 `:713` 起），但 `!tl.ok`（`:724→:740`）与 SKIP 分支（`:732→:748`）已漂移，引用时按新 sha 现测。唯一权威登记：`docs/testing/artifact-freeze.md §6.8`。

- 日期：2026-12-07
- 归属：toolbox-lead（L7 工具箱层）
- 冻结二进制：`target/artifacts/tensorlab-k44-e274fd2d-20261207-112909.exe`，181,098,496 B，SHA-256 `E274FD2D280F46E29DA3DE479EA747945B21A3DD56C3CC4B919DB8391EF54C12`（本单全部实测均绑这一颗）
- 对拍版本：`MATLAB R2026a`（`D:/Program Files/MATLAB/R2026a/bin/win64/MATLAB.exe -batch`，UTF-8 原始采集）
- 行号引用规则：一律「文件 sha 前 8 位 + 行号」。runner 本单用 `DDE14800`；`docs/testing/toolbox-testing-guide.md` 用 `D6AB99F3` + `:45`（原句）/ `:46`（勘误）

> **本单证据边界（Leader 2026-12-07 16:46 裁定写死，复跑前必读）**：本单全部实测绑定**冻结 exe `E274FD2D`**（`target/artifacts/tensorlab-k44-e274fd2d-20261207-112909.exe`，181,098,496 B）。L7 的 `.m` 是**运行期读盘**，所以本单是**改实现、零 build**——`convn-abnormal-6` 由 WARN 翻 PASS 本身就是「**同一 exe + 换 `.m`**」的对照实验（全队本轮唯一一个「改了实现还不用构建」的改动）。**但 `TL-FULL-FROZEN-RERUN` 换新 exe 后，本单结论必须在新 exe 上重验**：不得把本轮的 PASS / 13 例对齐直接搬进复跑口径，也不得读成「已经在新 exe 上验过」。
>
> **方法教训（进正文，不进脚注）**：TL 探针用 `sprintf('%g ', y(:))` 打印**空**结果时，TL 抛 `RunMat:sprintf:Error: not enough input arguments for format specifier`——输出形态**与 convn 自己报错一模一样**，第一版记录因此把 4 条记成「疑似实现缺陷」，实则**被测函数正常、报错的是打印代码**。这就是我们一直在防的**「把测量工具的错误当成被测对象的错误」**。修法：`numel(y) > 0` 才 `sprintf`（MATLAB 侧对空参返回空串不报错，**两侧不对称的镜像脚本本身就是伪证据源**）。已登记 `docs/testing/probe-traps.md` §1 事故 3。

---

## 1. 度量盲区判定（要求①）

### 1.1 结论先行

`convn-abnormal-6` 在 runner 里的判定**不是 PASS，是 WARN**；但这条 WARN 在结构上**不可能升到 FAIL**——因为 abnormal 桶的分支根本不看 MATLAB 侧。

### 1.2 判定代码（runner `DDE14800`）

```js
// toolbox_compare.mjs:713-717（DDE14800）
} else if (c.kind === "abnormal") {
  if (tl.ok) {
    verdict = "WARN";
    detail = "TensorLab 接受了越界输入（未报错）";
  ...
```

要点：`c.kind === "abnormal"` 分支只检查 `tl.ok`。`tl.ok === true` 时直接给 `WARN`，**既不读 `ml.ok`，也不做数值比较**。因此「MATLAB 报错 + TensorLab 静默」这一形态在 abnormal 桶的天花板就是 WARN，永不 FAIL，也永不进入数值比对。

### 1.3 最近一轮原始状态行（修复前，16:00 前后实跑）

`target/toolbox-tests/results.convn-before.json`（同次 `results.json` 备份）：

| 用例 | verdict | tl.ok | ml.ok | ml.error |
|---|---|---|---|---|
| `convn-abnormal-6` | **WARN** | true | false | `MATLAB:convnc:UnsupportedDataType SHAPE 必须为 'full'、'same' 或 'valid'。` |
| `convn-abnormal-7` | **WARN** | true | true | — |

detail 文案为「TensorLab 接受了越界输入（未报错）」。

历史基线同形：`docs/review/logs-2026-12-06-baseline/toolbox-report.2026-12-07-baseline.md:4683` 记 `convn-abnormal-6` … `ok` / `error: MATLAB:convnc:UnsupportedDataType …` / **WARN**。两轮独立采集一致。

### 1.4 盲区定性（不改 runner）

- 存在度量盲区：`MATLAB 报错 + TL 静默` ⇒ WARN，且**报告里 WARN 不计入红数**，「TL 静默算通过」的形态被 WARN 掩住。
- 已登记：`docs/gaps.md` C8 / V2.0 待办；`docs/testing/toolbox-testing-guide.md`（`D6AB99F3`）`:45` 亦以此例为实证（`:46` 是同日追加的勘误行）——按 Leader 2026-12-07 16:37 裁定，该句**原句一字未改**，只在其后补「**历史基线（16:0x 前，当时 WARN）**」与「**现态：16:2x 起为 PASS**」两句（抹掉历史等于伪造，故保留）。
- 本单**未改 runner 一个字符**（分桶口径属用户审批项）。修复后该用例转 PASS，盲区本身仍在（见 §5 待裁项）。

---

## 2. MATLAB 原文（要求②）

真 MATLAB 实跑采集（`target/toolbox-tests/probe_convn_case_matlab.out.txt`，UTF-8，NUL=0 / FFFD=0）：

```
ML_CASE[SAME]=ok size=[2 2]
ML_CASE[Same]=ok size=[2 2]
ML_CASE[VALID]=ok size=[1 1]
ML_CASE[bad]=err id=[MATLAB:convnc:UnsupportedDataType] msg=[SHAPE 必须为 'full'、'same' 或 'valid'。]
ML_CASE[]=err id=[MATLAB:convnc:UnsupportedDataType] msg=[SHAPE 必须为 'full'、'same' 或 'valid'。]
ML_3D_BAD=err id=[MATLAB:convnc:UnsupportedDataType] msg=[SHAPE 必须为 'full'、'same' 或 'valid'。]
```

另有类型面探针（`probe_convn_shape_types.out.txt`）：

```
ML_NUM1=err id=[MATLAB:convnc:UnsupportedDataType] msg=[SHAPE 必须为 'full'、'same' 或 'valid'。]
ML_STR_SAME=ok size=[2 2]                 % string 标量 "same" 合法
ML_CHAR_AB=err id=[MATLAB:convnc:UnsupportedDataType] msg=[…]
ML_LEADSPACE=err id=[MATLAB:convnc:UnsupportedDataType] msg=[…]   % ' same' 不裁空白，报错
```

- identifier 与 message **逐字照抄**：identifier 拼作 `convnc`（少一个 n），message 以 `。` 收尾——**不做通顺化、不去句号**（K50 裁决）。TL 侧代码注释里已写明这是 MATLAB 自己的拼法。
- 三条 MATLAB 事实是本节最要紧的部分：**SHAPE 大小写不敏感**（`'SAME'`/`'Same'`/`'VALID'` 全部合法）、string 标量合法、**SHAPE 校验先于维度检查**（3-D + 非法 SHAPE 报的是 SHAPE 错，不是维度错）。

---

## 3. 修复（要求③）

### 3.1 归属确认（先说清「改的到底是哪一份」）

- `toolbox` 下递归扫描 **529 个 `.m`**，`convn.m` **只有一份**：`toolbox/signal/convn.m`；全库**没有第二处** `convn(` 调用点（扫描脚本 `target/toolbox-tests/scan_convn_calls.cjs`，输出：`m files scanned: 529` / 唯一命中即该文件第 1 行定义）。⇒ 改这一份即改实现，无隐藏副本、无调用方连带影响。
- L7 是 `toolbox/**/*.m` 运行期读盘，**本次改动不需要 cargo build**（与 build2 无冲突）。
- 机制级归属证据：改动前后同一二进制、同一用例集，`convn-abnormal-6` 由 WARN 变 PASS（§4）——**只有实际被加载的那份实现被改，才会出现这个翻转**，这构成「改的就是活的这份」的对照实验。

### 3.2 改了什么

`F:\软件开发\TensorLab\toolbox\signal\convn.m`：65 行 → **75 行**，2,474 B，`U+FFFD`=0 / `NUL`=0 / LF（同目录 7 个兄弟 `.m` 均为 LF），SHA-256 `34080B3E33D6D615D9C1BDCA3B2A26BB2EF2E1E0A459280C80ADC4C1075E9BE5`。

1. 新增 SHAPE 白名单校验（置于维度检查**之前**，对齐 MATLAB 的报错优先级）：

```matlab
    if ~(strcmpi(shape, 'full') || strcmpi(shape, 'same') || strcmpi(shape, 'valid'))
        error('MATLAB:convnc:UnsupportedDataType', 'SHAPE 必须为 ''full''、''same'' 或 ''valid''。');
    end
    if size(a, 3) > 1 || size(b, 3) > 1
        error('convn:dims', 'convn currently supports 1-D and 2-D inputs');
    end
```

2. 三处分派 `strcmp` → `strcmpi`（`'SAME'` 要走 `same` 分支，不能落到 `else`）。
3. 文件头注释补 SHAPE 规则与「identifier 拼作 convnc 系照抄」。

> 上表是**第一段（SHAPE 白名单）**的三元组：75 行 / 2,474 B / `34080B3E…5E9BE5`。本文件随后又做了**第二段（空操作数语义，§3.4）**，当前终态为 **101 行 / 3,521 B / `88DC59D1E5C6473D8BD7757DDF83297F4363357BABA5C09B568FE969DB25B55A`**（`FFFD=0 / NUL=0 / LF`）。两段都可独立回退：删掉 §3.4 的 `isempty` 分支即回到第一段行为。

### 3.3 一处自我更正（差点引入新分歧）

第一版实现用的是 **`strcmp`（大小写敏感）**，跑完用例集是 `6 PASS / 1 WARN`，看起来已经交付。随后做的 MATLAB 类型面探针证明 **`'SAME'` / `'Same'` / `'VALID'` 在 MATLAB 里全部合法** ⇒ 第一版会让 TL 把 MATLAB 接受的输入报错，**修掉一个分歧、引入另一个**。改为 `strcmpi` 并重跑（§4 的 after 数据是改后的第二版）。

同一次探针还排除了两个看似更干净的写法：

| 候选写法 | 为什么不采用 | 证据 |
|---|---|---|
| `shape = lower(shape)` | TL 的 `lower` 对非字符入参**抛** `RunMat:lower:InvalidInput`，而 MATLAB 对 `convn(a,b,1)` 报的是 SHAPE 错 | `probe_lower.run.log`、`probe_convn_shape_types.out.txt` |
| 先 `ischar(shape)` 再 `lower` | TL `ischar(string('same'))=0`，会把 MATLAB **合法**的 string 标量判成非法 | `probe_strcmpi.run.log`：`TL_ISCHAR_STRING=[0]`、`TL_STRCMPI_STRING=[1]` |
| 直接用 `strcmpi`（最终） | TL `strcmpi(1,'full')=0` 不抛异常，string 标量返回 1，与 MATLAB 行为一致 | `probe_strcmpi.run.log`：`TL_STRCMPI_NUM=[0]` |

### 3.4 第二段：空操作数语义（Leader 2026-12-07 16:37 裁定「修 + 落 K58」）

**为什么单独列一段：这条的验收不能引用 runner verdict。** `convn-abnormal-7`（`convn(a,[],'full')`）在 runner 里 ML/TL 两侧 `ok` 都为 true ⇒ 落 `DDE14800:713-717` 的 WARN 分支，**数值从不比对**，修好了它还是 WARN。按 Leader 口径，本段证据全部来自**独立探针**（`probe_run.cjs` / `probe_matlab.cjs`，与 runner 同法：`spawnSync` + fd 直写 + UTF-8）。

**MATLAB R2026a 真值（13 例，`probe_convn_empty_matrix_ml.out.txt`，逐字）**：

| 输入 | MATLAB size | 值 |
|---|---|---|
| `convn([1 2;3 4],[],'full')` | 2×2 | 全 0 |
| `convn([1 2;3 4],[],'same')` | 2×2 | 全 0 |
| `convn([1 2;3 4],[],'valid')` | 2×2 | 全 0 |
| `convn([],[1 2],'full')` | 1×2 | 全 0 |
| `convn([],[1 2],'same')` / `'valid'` | 0×0 | — |
| `convn(7,[],'full'/'same'/'valid')` | 1×1 | 全 0 |
| `convn(zeros(0,3),[1 1],'full')` | 1×4 | — |
| `convn(zeros(0,3),[1 1],'same')` | 0×3 | — |
| `convn(zeros(0,3),[1 1],'valid')` | 0×2 | — |
| `convn([],[],'full')` | 0×0 | — |

**归纳出的规则（已写进 `convn.m` 头注）**：空 B ⇒ `zeros(size(A))`（与 SHAPE 无关）；空 A 且 `'same'` ⇒ `zeros(size(A))`；空 A 且 `'full'` ⇒ 逐维 `max(A+B-1, max(A,B))`；空 A 且 `'valid'` ⇒ 逐维 `max(A-B+1, 0)`。（`'valid'` 两式在非空输入下分别等于 `ro-2(rb-1)` 与 `ra-rb+1`，故对非空路径是恒等变换。）

**修前 / 修后（同一探针，13 例逐例）**：

| 探针 | 修前 TL | 修后 TL | MATLAB |
|---|---|---|---|
| `BEMPTY_FULL` | 1×1 | **2×2 全零** | 2×2 全零 |
| `BEMPTY_SAME` | 抛 `RunMat:IndexOutOfBounds` | **2×2 全零** | 2×2 全零 |
| `BEMPTY_VALID` | 抛 `RunMat:IndexOutOfBounds` | **2×2 全零** | 2×2 全零 |
| `AEMPTY_FULL` | 0×1 | **1×2 全零** | 1×2 全零 |
| `AEMPTY_SAME` | 0×0 | 0×0 | 0×0 |
| `AEMPTY_VALID` | 抛 `convn:valid` | **0×0** | 0×0 |
| `SCALAR_BEMPTY_FULL` | 0×0 | **1×1 零** | 1×1 零 |
| `SCALAR_BEMPTY_SAME` | 抛 `RunMat:IndexOutOfBounds` | **1×1 零** | 1×1 零 |
| `SCALAR_BEMPTY_VALID` | 抛 `RunMat:IndexOutOfBounds` | **1×1 零** | 1×1 零 |
| `AEMPTY0x3_FULL` | 0×4 | **1×4** | 1×4 |
| `AEMPTY0x3_SAME` | 0×3 | 0×3 | 0×3 |
| `AEMPTY0x3_VALID` | 抛 `convn:valid` | **0×2** | 0×2 |
| `BOTH_EMPTY_FULL` | 0×0 | 0×0 | 0×0 |

⇒ **修前 10/13 不符，修后 13/13 逐例 size + 逐元素值全部对齐；无第二层差异**（Leader 要求：若仍有第二层差异就停手上报，此处没有触发）。

**回归（同一二进制 `E274FD2D`，7 例用例集）**：`changed=0 missing=[]`，verdict 与 detail **逐条相同**（6 PASS / 1 WARN，`convn-abnormal-7` 仍是 WARN），八桶 `6+0+1+0+0+0+0+0=7=分母`。证据 `convn-emptyfix-diff.txt` / `convn-emptyfix.log`。

**一处探针自身的坑（留痕）**：第一版 TL 探针用 `sprintf('%g ', y(:))` 打印空结果，TL 报 `RunMat:sprintf:Error: not enough input arguments for format specifier`，**读起来像 convn 报错、其实是探针在报错**。已改成 `numel(y)>0` 才 `sprintf`。这类「探针自己抛错冒充被测对象抛错」是拿到假证据的常见来源。

**与 runner 的关系（口径声明）**：本段的验收**不引用** runner verdict；`convn-abnormal-7` 判定仍为 WARN，**不得**写成「已修好」。缺口与规则已登记 `docs/gaps.md` K58。

---

## 4. 三栏对比与不退化（要求④）

### 4.1 同函数 7 例：改前 / 改后（同一二进制 `E274FD2D`）

| 用例 | 改前 | 改后 | changed |
|---|---|---|---|
| `convn-normal-1` | PASS | PASS | |
| `convn-normal-2` | PASS | PASS | |
| `convn-normal-3` | PASS | PASS | |
| `convn-boundary-4` | PASS | PASS | |
| `convn-boundary-5` | PASS | PASS | |
| `convn-abnormal-6` | **WARN** | **PASS** | **YES** |
| `convn-abnormal-7` | WARN | WARN | |

逐条对照脚本 `target/toolbox-tests/convn_diff.cjs` 输出：`changed=1 missing=[]`（`target/toolbox-tests/convn-diff.txt`）。八桶核算（改后）：`PASS 6 + WARN 1 + FAIL 0 + TIMEOUT 0 + CRASH 0 + KNOWN 0 + KNOWN-CASE 0 + SKIP 0 = 7 = 分母`；改前 `PASS 5 + WARN 2 = 7`。

用例集三行口令（未改用例、未改 tol、未改 runner）：改前 `5 passed / 0 failed / 0 timeout / 0 crash / 2 warn`；改后 `6 passed / 0 failed / 0 timeout / 0 crash / 1 warn`。

### 4.2 数值面：正常/临界 5 例零漂移

`convn-normal-1/2/3`、`convn-boundary-4/5` 改前后 `max_abs=0.000e+0 max_rel=0.000e+0`，`tol=1e-12` 未动。⇒ 正常路径（`full`/`same`/`valid` 三条分派）**一个数没变**。

### 4.3 三栏（MATLAB / TL 改后 / TL 改前）

| 输入 | MATLAB R2026a | TL 改后 | TL 改前 |
|---|---|---|---|
| `convn(a,b,'full'/'same'/'valid')` | ok | ok（数值同 MATLAB） | ok（同） |
| `convn(a,b,'bad')` | err `MATLAB:convnc:UnsupportedDataType` + `SHAPE 必须为 'full'、'same' 或 'valid'。` | **err 同 id、同 message** | ok（静默返回 full） |
| `convn(a,b,'')` | err 同上 | err 同 id、同 message | ok（静默 full） |
| `convn(a,b,1)` | err 同上 | err 同 id、同 message | ok（静默 full） |
| `convn(a,b,'ab')` | err 同上 | err 同 id | ok（静默 full） |
| `convn(a,b,' same')` | err 同上 | err 同 id | ok（静默 full） |
| `convn(a,b,'SAME')` | **ok** 2×2 | **ok** 2×2 | ok（落到 `else`=full，2×2 巧合一致） |
| `convn(a,b,'Same')` | **ok** 2×2 | **ok** 2×2 | ok |
| `convn(a,b,'VALID')` | **ok** 1×1 | **ok** 1×1 | ok（**2×2，错**） |
| `convn(a,b,string('same'))` | ok 2×2 | ok 2×2 | ok |
| 3-D 输入 + `'bad'` | err（SHAPE 错） | err（SHAPE 错，已对齐优先级） | ok（静默 full） |
| 3-D 输入 + `'full'` | ok（MATLAB 支持 N-D） | err `convn:dims` | err `convn:dims`（**预存在限制，未变**） |

TL 侧证据：`probe_convn_parity_tl.out.txt`（NUL=0 / FFFD=0）、`probe_convn_3d_tl.out.txt`；MATLAB 侧见 §2。`convn:dims` 的 N-D 限制是本内核既有边界（文件头已声明「N-D subset」），本单**不扩 N-D 能力**，行为保持不变。

---

## 5. Leader 裁定与落地（2026-12-07 16:37）

1. **`convn-abnormal-7`（空 B）→ 裁定：修 + 落 K58**。已按 §3.4 修完（13/13 对齐，无第二层差异），K58 已写进 `docs/gaps.md`（现 `85,706 B / 219 行 / CRLF=219 / FFFD=0 / NUL=0 / SHA-256 B55D94C41FD0D332195E1D72881A64AC60F067BB677A91678756D52C5F2102A7`），K58 里把根因写成**度量盲区**（`DDE14800:713-717` 只判 `tl.ok`、不读 ml 侧、不比数值 ⇒ 天花板 WARN），并写明**本修复的证据来自探针、不是 runner**。K50 行同时回填「已修」状态 —— **回填的是 16:2x 第一段（SHAPE 白名单，§3.2）的历史状态，不是本段（§3.4 空操作数）的动作**；§3.4 与 K50 无关，未动 K50 的实现，勿读成「本轮又改了 K50」。**未改 runner 一个字符**。
2. **`toolbox-testing-guide.md` 的实证引用 → 裁定：不改写，加「历史基线」标注**。已落地（`DDA34C73` `:45`）：原句一字未删，其后补「历史基线（2026-12-07 16:0x 前，当时 verdict=WARN）」+「现态：16:2x 起为 PASS（依据本文档）」+ 一句「盲区本身没有消失，runner 未动」。
3. **新增用例 → 裁定：本轮不加**。四条已按 Leader 要求单列成 §7「建议用例清单」，交用户人工评审门统一批，**批之前不落 json**。
4. **并发留痕 → 已原样写入**：16:21 那次 convn 复跑在 build2 窗口内（起跑 `rustc.exe=12`、单函数 45.0s vs 无压 1.6s），当场报「我起/我退」并核过 `node.exe=0`；**「结论不受影响」的判据**：改后的两次复跑（16:30 `rustc.exe=0` / 1.6s、16:43 `rustc.exe=1` / 2.1s）都在 build 静默段完成，逐例 verdict 与 detail 与 16:21 受压跑**完全一致**（`changed=0`），且数值面三次均为 `max_abs=0.000e+0`。
5. **关于「不要拿 build1 老 exe 证明 convn 修复」的说明（本条请 Leader 核）**：L7 的 `.m` 是**运行期读盘**（`toolbox/**/*.m`，ADR-012 `addpath` 方式），**本单全部改动都不需要 cargo build、也不依赖 build2 产出**。所以本单证据绑的是冻结二进制 `E274FD2D`（K44 那颗），改动只是在同一颗 exe 下换 `.m` 文件——`convn-abnormal-6` 由 WARN 翻 PASS 本身就是「同一 exe + 新 `.m`」的对照实验。**待 build2 就位后，全量复跑仍应换新 exe**（那属于 FROZEN-RERUN 的口径），但这不影响本单结论的有效性。

---

## 6. 证据清单（全部在 `target/toolbox-tests/`）

| 文件 | 内容 |
|---|---|
| `results.convn-before.json` | 改前 7 例原始结果 |
| `results.knowncase-1543.bak.json` / `toolbox-report.knowncase-1543.bak.md` | 本单跑动前对 KNOWN-CASE 交付断面的备份（防覆盖丢证） |
| `convn-before.log` / `convn-after.log` / `convn-after2.log` | 三次 runner 跑的 stdout |
| `convn-before-dump.txt` / `convn-diff.txt` | 改前逐例原始字段（含 `ml.error` 原文）、改前改后逐条对照 |
| `convn_diff.cjs` / `scan_convn_calls.cjs` / `integrity.cjs` / `eol_check.cjs` | 对照、扫描、完整性、行尾检查脚本 |
| `probe_convn_case_matlab.out.txt` | MATLAB：SHAPE 大小写 / 空串 / 3-D 优先级 |
| `probe_convn_shape_types.out.txt` | MATLAB：非字符、string 标量、`'ab'`、`' same'` |
| `probe_convn_empty2_ml.out.txt` | MATLAB：空 B / 空 A 的尺寸与数值 |
| `probe_convn_parity_tl.out.txt` | TL 改后：10 种 SHAPE 全部对齐 |
| `probe_convn_3d_tl.out.txt` | TL：3-D 拒绝保持 `convn:dims`、空 B 仍 1×1 |
| `probe_lower.run.log` / `probe_strcmpi.run.log` / `probe_quote.run.log` | `lower`/`ischar`/`strcmpi`/转义引号 能力探针 |
| `probe_run.cjs` / `probe_matlab.cjs` | 与 runner 同法（`spawnSync` + fd 直写、UTF-8）的最小跑器 |
| `probe_convn_empty_matrix_ml.out.txt` | MATLAB：空 A / 空 B × 3 SHAPE 的 13 例真值（size + 逐元素值） |
| `probe_convn_empty_matrix_tl.before.txt` / `.after.txt` | TL 修前 / 修后同 13 例 |
| `convn_emptyfix_diff.cjs` / `convn-emptyfix-diff.txt` / `convn-emptyfix.log` | 空输入修复后的 7 例回归对照（`changed=0`）与 runner stdout |
| `probe_caps.out.txt` | TL 能力探针：`isempty` / `max(a,b)` / `zeros(0,3)` / `zeros(size(x))` 均可用 |
| `patch_k58.cjs` / `patch_guide_baseline.cjs` / `patch_report_fffd.cjs` | 文档定点改写脚本（CJK 锚点一律走脚本，不手打） |

> 所有探针输出均已核 `NUL=0 / FFFD=0`（UTF-8 直采，不经 PowerShell `*>`，避免 UTF-16LE 伪影）。

---

## 7. 建议用例清单（Leader 裁定：本轮不加，交用户人工评审门）

以下每一条都有 **MATLAB R2026a 实测行为**做依据、且现用例集**未覆盖**。**本轮一行 json 都没动**；用户批了才落 `tests/toolbox_cases/signal.json`。

| # | 建议用例 | MATLAB R2026a 实测 | 现集是否有 | 落位建议 |
|---|---|---|---|---|
| 1 | `y=convn(a,b,'SAME');` | **ok**，与 `'same'` 同值（大小写不敏感） | 无 | `convn-normal-4`（或 boundary） |
| 2 | `y=convn(a,b,'');` | err `MATLAB:convnc:UnsupportedDataType` + `SHAPE 必须为 'full'、'same' 或 'valid'。` | 无 | `convn-abnormal-8` |
| 3 | `y=convn(a,b,1);` | err 同上（非字符走同一报错，**不是**类型错） | 无 | `convn-abnormal-9` |
| 4 | 空 B：`y=convn(a,[],'full');`（可选再补 `'same'`/`'valid'`） | 2×2 全零（`same`/`valid` 同为 2×2 全零） | 有 `convn-abnormal-7`，但**两侧 ok ⇒ 落 WARN、不比数值** | 建议把 abnormal-7 移入 boundary（或新增 boundary 例）才能真正比到数值——**移位属改用例集，须用户批** |

> 第 4 条要点：**现有 `convn-abnormal-7` 永远比不到数值**（abnormal 桶只判 `tl.ok`），所以即便 §3.4 已修对，它在报告里仍是 WARN。若用户希望它成为真正的判据，需要么把它移到 `boundary`（改用例集），要么改 abnormal 的比对口径（改尺子，属 C8/V2.0）。两者都需要用户裁定，本层不代劳。

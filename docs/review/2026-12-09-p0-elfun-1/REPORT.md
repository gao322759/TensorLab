# TL-P0-ELFUN-K1 —— elfun 第 1 批 12 函数的 R2026a 对齐

- 单人：toolbox-lead（L7 工具箱与对标）
- 被检对象：`toolbox\ml-elfun\` 下 `acosd acot acotd acoth acsc acscd acsch asec asecd asech asind atan2d`
- 参照真值：MATLAB `R2026a`，`D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe -batch`
- 被测算子：`target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe`（180,750,848 B / `C6BAF9809B468271FF43868B8CEC6C66D0B9D068C38F516868F33F310CCDDAAD` / 2026-12-08 22:06），本单**一次未构建**
- 日期：2026-12-09

## §0 结论

**GO-WITH-RISK。** 12 个函数在 86 条探针上的 R2026a 一致率由 **79/86 提升到 85/86**（同二进制、同脚本、同输入，差异只来自盘上 `.m`）；`--category elfun` 在冻结锚上 **192 passed / 0 failed（八桶恒等式成立）**；24 条异常用例 **24 条全部真报错**；修前暴露的 **9 个 ±0 差异点已全部固化为正式用例**（9 条新尺子），判别力用**合成变异体实测**：9/9 判红（变异体级，原基线 body 不可复原，见 §7/§9）。剩下 1 条不一致与 7 条机制级缺陷**不在 L7**，已登记建议归属层，本单不跨层修。

## §1 交付物

### §1.1 修改的 `.m`（9 个，全部在 `toolbox\ml-elfun\`）

修的是 `x == ±0` 处的符号与无穷极限，不动算法主体：

| 文件 | 改点 | 修前行为 | R2026a 实测 |
|---|---|---|---|
| `acot.m` | `x==0` 分支 | 一律 `+pi/2` | `acot(+0)=+1.5707963267948966`，`acot(-0)=-1.5707963267948966` |
| `acotd.m` | `x==0` 分支 | 一律 `90` | `acotd(+0)=90`，`acotd(-0)=-90` |
| `acoth.m` | `x==0` 分支 | 一律 `+i*pi/2` | `acoth(+0)=+i*1.5707963267948966`，`acoth(-0)=-i*1.5707963267948966` |
| `acsch.m` | `x==0` 分支 | 一律 `Inf` | `acsch(+0)=Inf`，`acsch(-0)=-Inf` |
| `asech.m` | `x==0` 分支 | 一律 `Inf` | `asech(+0)=Inf`，**`asech(-0)=NaN`（非对称怪点，按实测复刻）** |
| `acsc.m` | `x==0` 分支 | `pi/2 - i*Inf`（`atan(-1i)` 拼极限） | `acsc(+0)=pi/2 - i*Inf`，`acsc(-0)=-pi/2 + i*Inf` |
| `acscd.m` | `x==0` 分支 | `90 - i*Inf`（同上） | `acscd(+0)=90 - i*Inf`，`acscd(-0)=-90 + i*Inf` |
| `asec.m` | `x==0` 分支 | `0 + i*Inf` | `asec(+0)=0 + i*Inf`，`asec(-0)=pi - i*Inf` |
| `asecd.m` | `x==0` 分支 | `0 + i*Inf` | `asecd(+0)=0 + i*Inf`，`asecd(-0)=180 - i*Inf` |

**共同改法（三层）**：① 零元符号取自 `sign(1 ./ real(x(i0)))`（`-0 → 1/(-0) = -Inf → -1`，两侧一致，探针 p01/q17）；② 无穷极限一律用 `complex(re, im)` 构造，**不再经 `atan(±1i)` / `Inf*1i`**；③ 数组分支先把 `y` 提升为复数容器（`y = complex(real(y), imag(y))`）再写零元，避免实数组赋值丢虚部。

### §1.2 新增 10 条用例（`tests/toolbox_cases/elfun.json`，只追加，不动任何既有用例/阈值/tol）

- `atan2d.boundary` +1：`y=atan2d([-1*0, -1*0], [0, -1]);`（带符号零的象限边界，R2026a `[0, -180]`）。
- 9 个 ±0 差异点各 +1 条（表达式与判别力见 §7）。每个所属函数的 `note` 末尾追加固定标注：`【本批加尺子·±0】boundary 该条为本轮新增：改前该点符号丢失/给 NaN，改后与 R2026a 逐位一致`。

### §1.3 探针与取证（`docs\review\2026-12-09-p0-elfun-1\probes\`）

生成器 6 个（`gen_elfun_truth.cjs`、`gen_elfun_prims{,2,3,4,5}.cjs`）、异常取证生成器 `gen_elfun_abnormal.cjs`、比对器 `compare_elfun.cjs`、用例固化脚本 `add_zero_cases.cjs`；`.m` 脚本 14 个、输出 17 个。**MATLAB 脚本与 TL 脚本由同一张探针表生成**，标签与顺序逐字相同。

## §2 证据

### §2.1 「`toolbox\**.m` 是否在运行期从盘上读」——先证明能测到

Leader 要求先验这一步再往下铺：

1. `which('acscd')` / `which('atan2d')` 在 TL 内报 `\\?\F:\软件开发\TensorLab\toolbox\ml-elfun\acscd.m` / `…\atan2d.m`，且行为确实由该 `.m` 决定（`tl_mount_check.m` 连跑 4 次输出除 `[VM n ms]` 外逐字节相同）——先证伪「`.m` 被内建遮蔽」的猜想；
2. 随后**只改盘上 `.m`、不构建**：同一冻结锚、同一脚本、同一输入，86 条探针一致率 79/86 → 85/86。

⇒ `m` 是**运行期装载**，elfun 整批可用冻结锚验证，**不需要构建窗口**。

### §2.2 修前偏差清单（9 条）

| 探针 | R2026a | 修前 TL（实测） |
|---|---|---|
| `acot([0 -0])` | `[1.5707963267948966 -1.5707963267948966]` | `[1.5707963267948966 1.5707963267948966]` |
| `acotd([0 -0])` | `[90 -90]` | `[90 90]` |
| `acoth([0 -0])` | `0 + [1.5707963267948966 -1.5707963267948966]i` | `0 + [1.5707963267948966 1.5707963267948966]i` |
| `acsch([0 -0])` | `[Inf -Inf]` | `[Inf Inf]` |
| `asech([0 -0])` | `[Inf NaN]` | `[Inf Inf]` |
| `acsc([0 -0])` | `[1.5707963267948966 -1.5707963267948966]` + `[-Inf Inf]i` | `[1.5707963267948966 1.5707963267948966]` + `[-Inf -Inf]i` |
| `acscd([0 -0])` | `[90 -90]` + `[-Inf Inf]i` | `[NaN NaN]` + `[-Inf -Inf]i` |
| `asec([0 -0])` | `[0 3.1415926535897931]` + `[Inf -Inf]i` | `[0 0]` + `[Inf Inf]i` |
| `asecd([0 -0])` | `[0 180]` + `[Inf -Inf]i` | `[NaN NaN]` + `[Inf Inf]i` |

（`acot_n3/acotd_n3` 那两条 4 元纯虚探针最初报"长度 4 vs 2"，追查后确认**是探针字面量被 TL 解析错**——§4-D5，不是函数缺陷；改逗号写法后 `acot([1i, 2i, -1i, -2i])` 两侧逐位一致。）

### §2.3 修后对齐（85/86）

`compare_elfun.cjs` 对 86 条探针逐标签比对（值探针比 real/imag 相对 1e-9；错误探针比 identifier）：

```
labels=86 match=85 mismatch=1
DIFF atan2d_a2  id MATLAB:minrhs vs RunMat:NotEnoughInputs
```

唯一不一致是**参数个数错误标识**（§4-D6），不在 L7。另 3 处为末位舍入（`acoth(2)` 1 ulp、`acotd(2i)` 4 ulp、`asecd([2 -2 1.5])` 1e-14），远在 `tol=1e-12` 内。

### §2.4 同一二进制前后对照（±0 修复）

| 项 | 值 |
|---|---|
| 二进制 | `target\debug\tensorlab.exe` 180,763,136 B / `C5CCBC18B0371D5D2CE92954580BA6234D35F992546BE832C07983697AB4D46E`（mtime 2026-12-09 01:10，本单未重建） |
| 输入 | `tl_elfun_prims3.m`（24 条 r01–r24，同文件同标签） |
| 修前输出 | `TL_PRIMS3.out.txt` 1,012 B / LF 25 |
| 修后输出 | `TL_PRIMS3_AFTER.out.txt` 1,031 B / LF 25 |
| 结果 | r01–r09 **9 条由「符号丢失/NaN」变为与 R2026a 一致**；r10–r24 无回归 |

同法用 `tl_elfun_prims4.m`（22 条标量 ±0）复查：`TL_PRIMS4_AFTER.out.txt` 与 `ML_PRIMS4.out.txt` 逐条一致（含 `asech(-0)=NaN`）。

### §2.5 对拍门禁（冻结锚）

```
node tests\toolbox_compare.mjs --category elfun --timeout 60 ^
  --tensorlab "F:\软件开发\TensorLab\target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe"

# 9 个 ±0 新增用例单独复核：--only-fn acot,acotd,acoth,acsch,asech,acsc,acscd,asec,asecd
⇒ 72 passed, 0 failed, 0 timeout, 0 crash, 0 warn, 0 known, 0 known-case, 0 skipped

# 全类终跑
⇒ 192 passed, 0 failed, 0 timeout, 0 crash, 0 warn, 0 known, 0 known-case, 0 skipped
```

八桶恒等式：PASS 192 + 其余七桶 0 = 192 = 本轮用例数 ⇒ 无漏桶。

**本批 12 函数用例数（从 JSON 直读）**：

| 函数 | 正常 | 临界 | 异常 | 备注 |
|---|---:|---:|---:|---|
| acosd | 3 | 2 | 2 | 未改 |
| asind | 3 | 2 | 2 | 未改 |
| acot | 3 | **3** | 2 | +1 ±0 |
| acotd | 3 | **3** | 2 | +1 ±0 |
| acoth | 3 | **3** | 2 | +1 ±0 |
| acsch | 3 | **3** | 2 | +1 ±0 |
| asech | 3 | **3** | 2 | +1 ±0 |
| acsc | 3 | **3** | 2 | +1 ±0 |
| acscd | 3 | **3** | 2 | +1 ±0 |
| asec | 3 | **3** | 2 | +1 ±0 |
| asecd | 3 | **3** | 2 | +1 ±0 |
| atan2d | 3 | **3** | 2 | +1 带符号零象限 |

账：本批 = 12×7 + 10 = **94 条**；elfun 全类 192 = 本批 94 + 其余 14 函数 98。

### §2.6 异常用例 24 条真报错取证

`ML_ABNORMAL.out.txt` / `TL_ABNORMAL.out.txt`（同表生成）。**24 条全部 `ERRID=` 命中，无一条 `NO_ERROR`**：

- **21 条两侧 identifier 相同**：20 条 `MATLAB:math:mustBeFloat`，加 `atan2d('x',1)` 同族。文案不同：MATLAB 中文「数据类型无效。参量必须为双精度值或单精度值。」vs TL「Invalid data type. Argument must be double or single.」——Leader 已裁定「locale 差异，不判」。
- **3 条 identifier 不同，全是"参数个数"族**：`acot(1,2)`、`asec(1,2)` → `MATLAB:maxrhs` vs `RunMat:TooManyInputs`（TL 文案 `semantic function acot expected 1 inputs, got 2`）；`atan2d(1)` → `MATLAB:minrhs` vs `RunMat:NotEnoughInputs`。Leader 已另建单，本批不修（§4-D6）。

## §3 两处 Leader 口径与 R2026a 实测不符（已当面更正，Leader 已收并认账）

1. **「`|x|>1` 的 asind/acosd 必须报同族错」→ 不成立。** R2026a **不报错、返回复数**：`asind(2) = 90 - 75.456129290216893i`、`acosd(2) = 0 + 75.456129290216893i`、`asind([2 -2]) = [90-75.456i, -90+75.456i]`、`acosd([2 -2]) = [0+75.456i, 180-75.456i]`。报错的只有非浮点输入（`asind('x')`、`asind(true)` → `MATLAB:math:mustBeFloat`）。两侧已一致，本单无需改动。
2. **「MATLAB 的 acot 值域与 atan(1/x) 不同（负实数相差 π）」→ 在 R2026a 上一致。** `acot(-1) = -0.78539816339744828`（= `atan(1/-1)`）、`acot([1 2 -1 -2]) = [0.78539816339744828 0.46364760900080609 -0.78539816339744828 -0.46364760900080609]`、`acot(0)=+1.5707963267948966`、`acot(-0)=-1.5707963267948966`。真正差 π 的是**纯虚且 `|x|<1`**：`acot(0.5i) = 1.5708 - 0.5493i`，`atan(1/(0.5i)) = atan(-2i) = -1.5708 + 0.5493i`。该支由 `.m` 按 ±π 补回，实测对齐。

## §4 机制级缺陷登记（本单**不修**，跨层）

逐条为实测（`measured`）；归属为**建议**，由对应层负责人裁定。

| 编号 | 现象（TL 实测） | R2026a | 建议归属 | 判定依据 |
|---|---|---|---|---|
| D1 | `asin(Inf)` → `NaN + NaN*i`；`asin(-Inf)` 同 | `1.5707963267948966 - Inf*i` / `-1.5707963267948966 + Inf*i` | **L2**（runmat 内建 `asin`） | `toolbox\` 下无 `asin.m`；有限输入 `asin(1e308)` 正常 |
| D2 | `atan(2i) = +1.5708 + 0.5493i`（实部符号反） | `atan(2i) = -1.5708 + 0.5493i` | **L2** | 同上；仅虚轴 `|Im|>1` 越分支切 |
| D3 | `atanh(Inf)` → `NaN` | `0 + 1.5707963267948966i` | **L2** | 同上 |
| D4 | `Inf * 1i` → `NaN + Inf*i`（实部被污染） | `0 + Inf*i` | **L2** | 标量复数乘法对 `Inf` 的 NaN 传播规则 |
| D5 | `[1i 2i -1i -2i]` → `numel = 2` | `numel = 4`；逗号写法两侧同 | **L3**（tl-parser 元素分隔） | `[2i -2i]` 在 TL 得标量 `0`（被当减法）；R2026a 规则「`x -y`（前空格后无空格）＝两个元素」 |
| D6 | 参数个数错误 identifier：`RunMat:TooManyInputs` / `RunMat:NotEnoughInputs` | `MATLAB:maxrhs` / `MATLAB:minrhs` | **L4**（语义函数调度；若判为内核产物则 L2） | 报错发生在进入函数体之前，`.m` 与 `arguments` 块都拦不住；identifier 命名空间为 `RunMat:*` |
| D7 | `angle(-0)` → `π` | `0` | **L2** | 与 D4 同族：`-0` 符号位在相位函数里被误用（`1/(-0)=-Inf` 正确，符号位本身保住了） |

**D5 的实际影响**：凡"空格 + 一元负号"的复数向量字面量都会少元素；本单已全部改逗号写法。这是我最初误记成 `acot/acotd` 缺陷的那两条，已在 §2.2 括注更正。

## §5 风险与阻塞

1. **`asech(-0) = NaN` 是复刻怪点**（中）：R2026a 对 `asech(+0)=Inf`、`asech(-0)=NaN` 不对称，我按实测复刻。MATLAB 若修正，本 `.m` 会跟随变红——"逐例对齐"的固有权衡。
2. **`Inf` 值本身进不了对拍口径**（中，已规避）：`toolbox_compare.mjs:645-662` 的 `maxError` 用 `tl - ml` 取模，`Inf - Inf = NaN ⇒ abs = NaN ⇒ FAIL`（实测：直接写 `y=acot([1i, 2i, -1i, -2i]);` 的用例 FAIL，`abs=NaN`）。故 ±0 用例一律写成**有限投影**：保住"符号/极限方向"的判别力，**不校验 Inf 幅值**——幅值证据只在探针（§2.4）。
3. **D1–D7 未修**（中）：任何依赖 `asin(±Inf)` / `atan(虚轴)` / `Inf*1i` / 空格负号复数向量的新 `.m` 都会踩到；本批逐函数**临时绕行·非根治**：后续任何新 `.m` 只要碰 `±Inf` 或虚轴越分支，就会再踩同一族。
4. **新尺子只覆盖 ±0**（低）：其余 84 条仍是原有"齐但弱"的用例；同族弱断言普查归 `TL-TESTS-WRONG-BASELINE-SWEEP`（app-ide）。

## §6 三元组

口径一律：`口径B = LF(0x0A) 计数 + (末字节 ≠ 0x0A ? 1 : 0)`；本单所有文件 `CRLF = 0`、末字节均为 `0x0A`，故 口径A = 口径B = LF。

| 文件 | bytes | LF/口径B | sha256 |
|---|---:|---:|---|
| `toolbox/ml-elfun/acot.m` | 1,718 | 40 | `D539AD074042F0B89A9D9942B6959EAE05AB2E697DB53733258A543A1074E919` |
| `toolbox/ml-elfun/acotd.m` | 1,512 | 38 | `F9AFCD8A30805DA6E2C3F3812AAD307F53CC00A264BCEEA7375A4FAD6DC2E02B` |
| `toolbox/ml-elfun/acoth.m` | 1,822 | 43 | `066D05263FD89C0246C7868FCB700A48309B9D6A7B2B8B94832DEC7BA5F1F900` |
| `toolbox/ml-elfun/acsch.m` | 1,086 | 29 | `384E7EBF0D3CB99E6D72C47BBB07E494720F00EC1EECAEC75671C1F9DEDA8BEE` |
| `toolbox/ml-elfun/asech.m` | 1,292 | 36 | `D893F6F4B6E0A16EF32BE91CFECF543C6E141E5FA4DBC30FFBEA8BF99B672C10` |
| `toolbox/ml-elfun/acsc.m` | 1,344 | 33 | `C523D9BDB729E1C349FC15F03F5362F2375960AC3795CF79602891F77334264E` |
| `toolbox/ml-elfun/acscd.m` | 1,343 | 33 | `D6F7B39C4B7AF886DF45169B175E5FF592AE2CC1537350D6C2B72A726B036A10` |
| `toolbox/ml-elfun/asec.m` | 1,520 | 40 | `D8EC4CD1F96B3A34CE5D30FDEE39E851E11F7D5F572DFD6130C10D422D65EEDB` |
| `toolbox/ml-elfun/asecd.m` | 1,455 | 39 | `920DA6E3069BBE2490AF609796D6FDB0CFAEE25DCDAB2B308852572073762D68` |
| `tests/toolbox_cases/elfun.json` | 15,893 | 547 | `62F5B09FD242A6A7F11F7265D1A110D97363025E91251091FCB155F5D81CD31A` |

**记账缺口（如实登记）**：9 个 `.m` 的**修前三元组未在改动前采集**（先改后记账），故只给修后值；修前行为改用**同一二进制的探针输出**（`TL_PRIMS3.out.txt`）作对照，见 §2.4。`elfun.json` 演进（均为当时实测）：修前 13,068 B → 加 `atan2d` 一条 13,552 B → 加 9 条 ±0 用例 **15,893 B（当前态）**。

## §7 加尺子：9 条 ±0 用例固化

Leader 指出"探针有差异而原有用例一条没抓到"，要求把差异点固化为正式用例。实际差异点是 **9 个**（§2.2 全表），全部固化。因 `Inf` 不可比（§5-2），用例写成**有限投影**：只断言符号方向/极限方向/isnan，不断言 Inf 幅值。

| # | 函数 | 新增用例（原文） | R2026a 期望 | 变异体上实测输出 | 判别力 |
|---|---|---|---|---|---|
| 1 | acot | `y=[acot(0), acot(-1*0)];` | `[1.5707963267948966 -1.5707963267948966]` | `[1.5707963267948966 1.5707963267948966]` | 差 π ⇒ 红 |
| 2 | acotd | `y=[acotd(0), acotd(-1*0)];` | `[90 -90]` | `[90 90]` | 差 180 ⇒ 红 |
| 3 | acoth | `y=[imag(acoth(0)), imag(acoth(-1*0))];` | `[1.5707963267948966 -1.5707963267948966]` | `[1.5707963267948966 1.5707963267948966]` | 差 π ⇒ 红 |
| 4 | acsch | `y=[sign(acsch(0)), sign(acsch(-1*0))];` | `[1 -1]` | `[1 1]` | 差 2 ⇒ 红 |
| 5 | asech | `y=[sign(asech(0)), double(isnan(asech(-1*0)))];` | `[1 1]` | `[1 0]` | 差 1 ⇒ 红 |
| 6 | acsc | `y=[real(acsc(0)), real(acsc(-1*0)), sign(imag(acsc(0))), sign(imag(acsc(-1*0)))];` | `[1.5707963267948966 -1.5707963267948966 -1 1]` | `[1.5707963267948966 1.5707963267948966 -1 -1]` | π 与 2 ⇒ 红 |
| 7 | acscd | `y=[real(acscd(0)), real(acscd(-1*0)), sign(imag(acscd(0))), sign(imag(acscd(-1*0)))];` | `[90 -90 -1 1]` | `[90 90 -1 -1]` | 180 与 2 ⇒ 红 |
| 8 | asec | `y=[real(asec(0)), real(asec(-1*0)), sign(imag(asec(0))), sign(imag(asec(-1*0)))];` | `[0 3.1415926535897931 1 -1]` | `[0 0 1 1]` | π 与 2 ⇒ 红 |
| 9 | asecd | `y=[real(asecd(0)), real(asecd(-1*0)), sign(imag(asecd(0))), sign(imag(asecd(-1*0)))];` | `[0 180 1 -1]` | `[0 0 1 1]` | 180 与 2 ⇒ 红 |

### §7.1 判别力怎么测的（**变异体级实测**，不是推断）

原基线 body **不可复原**（改前未采集三元组，也没有副本，见 §6 记账缺口），所以做不到"把原 body 放临时目录"那种 (a) 方案。改用**合成变异体**做真实运行：

1. `gen_elfun_mutants.cjs` 读当前 9 个 `.m`，**逐字保留 body**，只在函数末尾追加一个显式标记 `% ==== MUTANT` 的块，把 `x == ±0` 的取值强行改回**修前语义（±0 不区分符号，一律取 +0 处的值）**：acot→`pi/2`、acotd→`90`、acoth→`complex(0,pi/2)`、acsch→`Inf`、asech→`Inf`、acsc→`complex(pi/2,-Inf)`、acscd→`complex(90,-Inf)`、asec/asecd→`complex(0,Inf)`。
2. 变异体落 `.tmp\elfun_mutants\`（**不进 `toolbox\`，主树保持干净**；事后复核 9 个 `.m` 的 bytes+sha256 与 §6 逐字一致）。
3. `tl_elfun_mutant9.m` 先 `addpath('F:\软件开发\TensorLab\.tmp\elfun_mutants')`，再用 **9 条用例的原表达式**跑一遍；`WHICH acot = \\?\F:\…\.tmp\elfun_mutants\acot.m`、`WHICH asecd = …\asecd.m` 证明前置生效。
4. 结果 `TL_MUTANT9.out.txt`：**9 条全部与 R2026a 期望不符 ⇒ 9/9 判红**（值见上表"变异体上实测输出"列）。

**诚实边界**：这是**变异体级**实测——证明"若 ±0 分支退回修前语义，这 9 条必红"，**不等于**"在原基线字节上跑过"。原基线缺失这件事已列入 §9 未验证清单，请勿按"已在原始改前实现上验证"引用。

**对照（正例）**：同一批表达式在当前实现上逐条等于 R2026a（`ML_PRIMS5.out.txt` 374 B / LF 9 / `252025F6…` vs `TL_PRIMS5.out.txt` 380 B / LF 10 / `7ABF65E1…`，TL 多 1 行 `[VM n ms]`）。

## §8 未做 / 不做

- 不改 `toolbox\` 之外的实现文件；不动内核 crates；不改判据/tol/known 白名单。
- 不用 `nargin`/`varargin` 声明可选参数。
- D1–D7 只登记不修（含 D6：Leader 已另建单，本批不沾）。
- 未评估其余 14 个 elfun 函数的 ±0 语义（不在本批范围）。

## §9 收口补证（Leader 02:42 验收要求）

### §9.1 门禁与判别力的 raw 文件（验收只认这几份）

| raw 文件 | bytes | LF | CRLF | 口径B | sha256 | 内容 |
|---|---:|---:|---:|---:|---|---|
| `probes/TL_ELFUN_FINAL_FULL.out.txt` | 1,673 | 32 | 0 | 32 | `6EC9E94D4C8F2737E6D6D2D9FAFAB61E7EBB78D0C001B7E7C1287C3B7B61D4DC` | `--category elfun` 全量原文，含 `192 passed, 0 failed, 0 timeout, 0 crash, 0 warn, 0 known, 0 known-case, 0 skipped` 与 26 个函数的逐函数计时行 |
| `probes/TL_ELFUN_ZERO9.out.txt` | 779 | 15 | 0 | 15 | `17652FE32B1D695F9A8BFBD279597A8E7AF29CC7BB0F86ABE531F5C3E2FED764` | 9 个 ±0 函数 `--only-fn` 复核：`72 passed, 0 failed …` |
| `probes/TL_MUTANT9.out.txt` | 496 | 12 | 0 | 12 | `A84C6D64B4E335C16EF096E13A1ACB51C49151A07F84353FF3A4DB7790E626A2` | 变异体上 9 条原表达式的实测输出（含 2 行 `WHICH` 指向 `.tmp\elfun_mutants\`） |
| `probes/ML_PRIMS.out.txt` | 1,151 | 30 | 30 | 30 | `E4E9B33B11021AC0C02D79C5C7E2689033B1C22A7EBA21BB184CA8110EBE887D` | MATLAB 侧 p01…（**CRLF=30，MATLAB 文本模式产物**） |
| `probes/TL_PRIMS.out.txt` | 844 | 31 | 0 | 31 | `72F50A4EAF25ECA33C1239DAF8C37C8207310401E9F5AFA33639206B3493A6D2` | TL 侧同位探针 |

### §9.2 `1/(-0) = -Inf`（D7 判定依据）的 raw 指认

- 探针定义：`gen_elfun_prims.cjs:5` → `["p01", "1/nz", "value"]`，其中 `nz = -1*0`（故 `1/nz = 1/(-0)`）。
- **MATLAB 实测**：`ML_PRIMS.out.txt` **第 1 行** = `p01 RE=-Inf IM=0`（1,151 B / 口径B 30 / `E4E9B33B…887D`）。
- **TL 实测**：`TL_PRIMS.out.txt` **第 1 行** = `p01 RE=-Inf IM=0`（844 B / 口径B 31 / `72F50A4E…A6D2`）。
- 因此 `-0` 的符号位在**求逆**这一步是保住的（两侧都得到 `-Inf`，不是 `+Inf`）；而 `angle(-0)` 在 TL 给 `π`、R2026a 给 `0` ⇒ 问题落在**相位函数**而不是符号位存储。这一条支撑 D7 归 L2，见 §4。

### §9.3 未验证清单（供 `TL-FINAL-REGATE` 汇总）

1. **9 条 ±0 用例的判别力只有"变异体级"证据**：原基线 body 不可复原（改前未采集三元组、无副本 ⇒ 无法做 `equalBEFORE=true` 校验），故"在原改前实现上 9/9 红"**未验证**；已验证的是"在恢复修前 ±0 语义的合成变异体上 9/9 红"。
2. **9 个 `.m` 的修前三元组缺失**（同上根源）：报告只给修后值，修前行为以同二进制探针输出替代。
3. **`Inf` 幅值不在门禁口径内**：9 条用例只断言符号/极限方向/isnan，幅值证据仅存于探针（`ML_PRIMS3`/`TL_PRIMS3`）。要进跑口径需改 `maxError` 比较口径 = **改尺子**，已列用户裁决项，本单不动脚本。
4. **其余 84 条既有用例仍是"齐但弱"**：本单未做全类强度普查（归 `TL-TESTS-WRONG-BASELINE-SWEEP`）。

### §9.4 变异体登记（**证据位在 docs，不依赖 `.tmp`**）

生成方式 `gen_elfun_mutants.cjs` → `.tmp\elfun_mutants\` → 交付副本 `docs\review\2026-12-09-p0-elfun-1\mutants\`（`.tmp` 可能被清，**本目录才是交付位**）。

**单点变更校验（必须只改一处语义）**：`verify_mutants_single_change.cjs` 从每个 mutant 里剥掉追加块后与主树 `.m` 逐字节比较 ⇒ **9/9 `only_block_removed_equals_main=true`**，追加块一律 13 行（`VERIFY_MUTANTS.out.txt` 665 B / LF 10 / CRLF 0 / 口径B 10 / `8D3F06B031440EA42958CBCB131F31C439C18C8954E6160BC056B553FEEF8AC4`）。

全部 mutant：`CRLF=0`、末字节 `0x0A` ⇒ 口径A = 口径B = LF。

| mutant 文件 | bytes | LF/口径B | CRLF | mutant sha256 | 主树 bytes | 主树 sha256 | 唯一差异（相对当前 body） |
|---|---:|---:|---:|---|---:|---|---|
| `mutants/acot.m` | 2,126 | 53 | 0 | `7F66678346AAF0F55C485CF2C24AB3C008D903AC307518EF4FB63FA2A0CDC344` | 1,718 | `D539AD074042F0B89A9D9942B6959EAE05AB2E697DB53733258A543A1074E919` | ±0 一律 → `+pi/2`（当前：`sign(1/real(x))*pi/2`，`-0` 给 `-pi/2`） |
| `mutants/acotd.m` | 1,914 | 51 | 0 | `03C8E403F77200BD07D21F3392E102033D488DE368934A9DBD19BB4BA1762D49` | 1,512 | `F9AFCD8A30805DA6E2C3F3812AAD307F53CC00A264BCEEA7375A4FAD6DC2E02B` | ±0 一律 → `90`（当前：`-0` 给 `-90`） |
| `mutants/acoth.m` | 2,266 | 56 | 0 | `51D915E0212D79CD7822354507B0262349BED66F7C3B5F29CAF7BDAAC5A1C724` | 1,822 | `066D05263FD89C0246C7868FCB700A48309B9D6A7B2B8B94832DEC7BA5F1F900` | ±0 一律 → `+i*pi/2`（当前：`-0` 给 `-i*pi/2`） |
| `mutants/acsch.m` | 1,491 | 42 | 0 | `65D3D881C74AE765A7F9668E02353CCF0630F881DEEBF846ED66C86C2BE32ECD` | 1,086 | `384E7EBF0D3CB99E6D72C47BBB07E494720F00EC1EECAEC75671C1F9DEDA8BEE` | ±0 一律 → `+Inf`（当前：`-0` 给 `-Inf`） |
| `mutants/asech.m` | 1,697 | 49 | 0 | `2152F76A511EC801BDE689D34A88FD2FA029256BB8A029627B98B1DCC49D8173` | 1,292 | `D893F6F4B6E0A16EF32BE91CFECF543C6E141E5FA4DBC30FFBEA8BF99B672C10` | ±0 一律 → `Inf`（当前：`+0`→`Inf`、`-0`→`NaN`） |
| `mutants/acsc.m` | 1,797 | 46 | 0 | `94B32392564C2F50E8B09C5825087B0FD09470D21F946703CE61E1B09635C42E` | 1,344 | `C523D9BDB729E1C349FC15F03F5362F2375960AC3795CF79602891F77334264E` | ±0 一律 → `pi/2 - i*Inf`（当前：`-0` 给 `-pi/2 + i*Inf`） |
| `mutants/acscd.m` | 1,790 | 46 | 0 | `20323DF394A8583529A0CA628CC740E0FB569ACE3270F29825F6A98AEE0891EB` | 1,343 | `D6F7B39C4B7AF886DF45169B175E5FF592AE2CC1537350D6C2B72A726B036A10` | ±0 一律 → `90 - i*Inf`（当前：`-0` 给 `-90 + i*Inf`） |
| `mutants/asec.m` | 1,961 | 53 | 0 | `812E04844152CC65D4299814C3667E1B05880E88EF10899982046E35031B6147` | 1,520 | `D8EC4CD1F96B3A34CE5D30FDEE39E851E11F7D5F572DFD6130C10D422D65EEDB` | ±0 一律 → `0 + i*Inf`（当前：`-0` 给 `pi - i*Inf`） |
| `mutants/asecd.m` | 1,896 | 52 | 0 | `3725DD30AE930726DF1B19FF830CB251A1B5D3941AFFDB16CA97DDE32249CA28` | 1,455 | `920DA6E3069BBE2490AF609796D6FDB0CFAEE25DCDAB2B308852572073762D68` | ±0 一律 → `0 + i*Inf`（当前：`-0` 给 `180 - i*Inf`） |

**变异体运行证据**：`TL_MUTANT9.out.txt`（496 B / LF 12 / `A84C6D64…26A2`），其中 2 行 `WHICH` 指向 `\\?\F:\…\.tmp\elfun_mutants\{acot,asecd}.m` 证明前置生效；运行后用 `bytes+sha256` 复核主树 9 个 `.m` 与 §6 逐字一致（未被污染）。

### §9.5 `ML_PRIMS` 与 `TL_PRIMS` 的行数 / 行尾口径（D3 口径写死）

| 文件 | bytes | LF | CRLF | 末字节 | 非空记录行 | 行尾风格 |
|---|---:|---:|---:|---|---:|---|
| `probes/ML_PRIMS.out.txt` | 1,151 | 30 | 30 | `0x0A` | **30**（`p01`…`p30`） | **CRLF**（MATLAB 文本模式） |
| `probes/TL_PRIMS.out.txt` | 844 | 31 | 0 | `0x0A` | **31**（`p01`…`p30` + 1 行运行期 `[VM 1226.0 ms]`） | **LF** |

两侧都**带末尾换行**（末字节 `0x0A`）。**记录数差 1 行不是丢字段**，是 TL 运行期的 `[VM n ms]` 计时行；**行尾风格不同**（一侧 CRLF、一侧 LF）。

⇒ **跨这两个文件只比对归一化后的字段值**（`pNN` 标签 + `RE=`/`IM=` 数值，比对前剔除 `[VM …]` 行），**不比原始字节**；直接逐字节比对会把行尾差异误判成值差异。本报告所有"两侧逐位一致"的措辞均指**归一化字段值**。

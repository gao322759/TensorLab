# imnoise 参数校验取证（**只读，未改实现、未跑 MATLAB、未构建**）

- 任务：`TL-L7-IMNOISE-PARAM-VALIDATION`（**未认领**：spfun 单在 in_progress，框架拒绝第二单；Leader 20:44 授权「无认领挂靠执行」，只做只读取证）
- 构建冻结：compare 绑 exe `BB986306…79DE`，本轮**不起 cargo、不跑 compare**
- M 窗口：本文件不含任何 MATLAB 实采结果；真值脚本已落盘等窗口（§5）
- 口径：bytes + sha256 + LF（0x0A）+ CR；CRLF 会显式标出

---

## §1 缺口逐行定位（`toolbox\image\imnoise.m`，1,226 B / `45C6E4D3D841DF67DE28F731348A41795F3357D196AD646DF5CC9A7E88A7F17C` / LF 48 / CR 0）

原文关键段（15 行）：

```
 6	    arguments
 7	        I
 8	        type = 'gaussian'
 9	        a double = 0
10	        b double = 0.01
11	    end
12	    sz = size(I);
13	    if strcmpi(type, 'speckle')
14	        J = I + I .* randn(sz) * sqrt(b);
15	    elseif strcmpi(type, 'gaussian')
16	        J = I + a + sqrt(b) * randn(sz);
17	    else
18	        % salt & pepper
19	        d = 0.05;
20	        if a > 0
21	            d = a;
22	        end
```

| # | 缺陷 | 精确位置 | 后果 |
|---|---|---|---|
| **D1** | `type` **无取值校验**：只做两次 `strcmpi`，其余一律落 `else` 当 salt & pepper | `:13` / `:15` / `:17-18` | `imnoise(A,'bad')` 被当成 salt & pepper **正常返回**（= abnormal-6 格） |
| **D2** | `I` **无空/尺寸校验** | `:7`（`arguments` 里 `I` 无任何 validator）+ `:12` | `imnoise([],'gaussian')`：`sz=[0 0]` ⇒ `randn([0 0])` 得空数组、`:36-47` 的 clamp 循环 `1:0` 不执行 ⇒ 返回空（= abnormal-7 格） |
| **D3** | **`D=0` 被静默改成 `0.05`** | `:19-22`（`d=0.05; if a>0; d=a; end`） | `imnoise(A,'salt & pepper',0)` 本应**零噪声**（MATLAB 语义），此实现按 0.05 撒噪 ⇒ **落在 boundary 用例 `imnoise-boundary-4` 上，且该格因 `matlab:false` 落 SKIP，从没人发现**。**这条比「不报错」更坏：它给出错误的值。** |
| **D4** | `b`（方差）无 `>= 0` 校验 | `:10` + `:14`/`:16` 的 `sqrt(b)` | 负方差 ⇒ `sqrt(负数)` 得复数或报内核错，行为未取证（§5 C8 待采） |
| **D5** | `I` 无 class/range 校验 | `:7` | uint8/uint16/double 语义差异未处理；`:36-47` 一律 clamp 到 `[0,1]`，对 uint8 输入语义可疑 |
| **D6** | `arguments` 块只声明类型不给 validator | `:6-11` | `a double` / `b double` 只保证类型，不保证取值域；与本项目纪律（`arguments` 声明可选项）形式上合规、实质未校验 |

**D3 是本轮静态阅读的意外发现**，按纪律必须先报不改（§7）。

---

## §2 两格 WARN 的原文（逐字）

来源：`docs\review\2026-12-09-final-regate\raw\toolbox-report_seg11_image.md`（40,925 B / `A430998F67083EF41F834B58B310753DB25A16236BCC8B7F5C39D394B2FA9A42` / LF 415 / CR 0）`:230` 起 `## \`imnoise\`` 节：

```
239: | `imnoise-abnormal-6` | abnormal | `J=imnoise(A,'bad');` | ok | N/A | **WARN** | TensorLab 接受了越界输入（未报错） |
240: | `imnoise-abnormal-7` | abnormal | `J=imnoise([],'gaussian');` | ok | N/A | **WARN** | TensorLab 接受了越界输入（未报错） |
```

同节 `:234-238` 五格全 `SKIP`（`未与 MATLAB 对比（无对应函数/工具箱）`），**含 boundary-4 `imnoise(A,'salt & pepper',0)`** —— 正是 §1 D3 那条静默错值所在格。

⚠ **两份归档字节完全相同**：`report_pre_seg13_203655.md` 与 `toolbox-report_seg11_image.md` 同为 40,925 B / `A430998F…B2FA9A42` / LF 415 ⇒ **只能算一个证据源，不是两源互证**。

---

## §3 判定链排位：静态核死 + **对我 20:44 说法的自我订正**

原文（`tests\toolbox_compare.mjs`，读取于 2026-12-09 20:36–20:39）：

- abnormal 分支 `:718-728`：
```
718:  } else if (c.kind === "abnormal") {
719:    if (tl.ok) {
720:      verdict = "WARN";
721:      detail = "TensorLab 接受了越界输入（未报错）";
722:    } else {
723:      detail = `TensorLab 按预期报错：${tl.error}`;
724:      if (!noMatlab && c.matlab && ml && ml.ok) {
725:        verdict = "WARN";
```
- `matlab:false` 报错豁免分支 `:741-744`：
```
741:  } else if (!tl.ok && !c.matlab) {
742:    verdict = "SKIP";
743:    detail = `TensorLab 报错，但本用例无 MATLAB 对照（matlab:false），报错不可判对错：${tl.error}`;
```

**静态事实（代码顺序，不是推断）**：
1. `:718` 的 abnormal 分支**先于** `:741` ⇒ `matlab:false` 的 abnormal 用例**永远走不到 SKIP**。
2. `matlab:false` 且 **TL 报错**的 abnormal ⇒ 落 `:722-723` 的 **PASS**（`:724` 的 `c.matlab` 为假，进不去 WARN）。
3. `matlab:false` 且 **TL 未报错**的 abnormal ⇒ 落 `:719-721` 的 **WARN**。
4. `detail` 文本 `TensorLab 接受了越界输入（未报错）` **只在 `:721` 出现** ⇒ 见到这句话等价于 `tl.ok === true`。

**自我订正**：我 20:44 消息把「imnoise 两格是 WARN」与「`:741-744` 排在 abnormal 之后」说成因果链，**这是错的**。这两格 WARN 的成因是 **`tl.ok === true`**（事实 3+4），与 SKIP 排位无关；`:741-744` 的排位解释的是**另一批**（`matlab:false` + TL 报错 ⇒ 落 PASS 而非 SKIP）。结论方向（「不是 FAIL ≠ 不是缺陷」）不变，但成因链必须按本节重写。

---

## §4 同类面 40 条（静态取数，可复核）

扫 `docs\review\2026-12-09-final-regate\raw\*.md` 共 46 个归档报告，抓 `detail` 含「接受了越界输入」的行：

| 口径 | 值 |
|---|---:|
| 命中行数（**含重复**，同一用例在多个段报告里各占一行） | **64** |
| **按用例 id 去重** | **40** |
| 去重后 · MATLAB 侧也 `ok`（双方都不报错） | 24 |
| 去重后 · **MATLAB 侧 `error`（真值现成，identifier 就在归档文本里）** | **11** |
| 去重后 · MATLAB 侧 `N/A`（无对照） | 5 |

**与 platform 复算的 40 条一致**（口径：按用例 id 去重；我的扫描器与它的实现不同 ⇒ **双源独立一致**）。

**11 条真值现成的 identifier**（无需 M 窗口即可用，逐字取自归档文本）：

| 用例 | MATLAB identifier |
|---|---|
| `imadjust-abnormal-7` | `images:imadjust:lowMustBeSmallerThanHigh` |
| `imcrop-abnormal-7` | `MATLAB:parseInputsOverTwo:expectedVector` |
| `imquantize-abnormal-6` | `MATLAB:imquantize:expectedVector` |
| `imquantize-abnormal-7` | `MATLAB:imquantize:expectedIncreasing` |
| `imrotate-abnormal-6` | `images:imrotate:unrecognizedInputString` |
| `imtranslate-abnormal-7` | `images:imtranslate:threeDimensionalTranslationImageMismatch` |
| `label2rgb-abnormal-6` | `images:label2rgb:colormapNumColorsTooSmall` |
| `dlqr-abnormal-7` | `Control:design:lqr2` |
| `initial-abnormal-6` | `Control:analysis:utCheckComputability1` |
| `place-abnormal-7` | `Control:design:place4` |
| `ss2tf-abnormal-6` | `Controllib:general:IncorrectIU` |

⚠ 归档文本的 message 段在 GBK 控制台下显示为乱码（UTF-8 文件按 GBK 读所致）；**上表只取 ASCII 的 identifier 前缀**，未采信任何 message 文字。
⚠ 这 11 条里 4 条属 `control`（不在我 L7-image 面），列出仅供「同型缺陷」范围参考，不据以改代码。

---

## §5 真值脚本（**已落盘，未运行**；等 M 窗口）

`.tmp\imnoise\ML_imnoise_truth.m`（2,563 B / 见旁挂三元组），9 格，全部只打 ASCII 标签 + 结构量（`class` / `size` / `min` / `max` / **变更像素数**），**不比对随机数值**：

| 格 | 调用 | 想定的事 |
|---|---|---|
| C1 | `imnoise(uint8, 'bad')` | D1 的 identifier + msg |
| C2 | `imnoise([], 'gaussian')` | D2 的 identifier + msg |
| C3 | `imnoise(double, 'gaussian')` | 合法锚点（结构量） |
| C4 | `imnoise(double, 'salt & pepper', 0)` | **D3 的判据**：`changed` 必须为 0；若 MATLAB 报错则 D3 需改判 |
| C5 | `imnoise(double, 'salt & pepper', 1)` | 边界 1 的 `changed`/`nzero`/`none` |
| C6 | `imnoise(double, 'speckle', 0.1)` | 合法锚点（结构量） |
| C7 | `imnoise('abc','gaussian')` | char 图像的 identifier（关联 char 隐式转换族） |
| C8 | `imnoise(double,'gaussian',0,-0.01)` | D4 负方差行为 |
| C9 | `imnoise(double,'GAUSSIAN')` | 大小写是否接受（决定 `strcmpi` 是否够用） |

跑法（窗口到手后）：先发「我要用 M」→ 单次 `-batch`、自限 ≤180 s → 先发「出窗口」再报数 → 自算三元组。

---

## §6 定层（初判，待真值确认后定稿）

**L7 纯 m**，判据：
1. 缺口在 `toolbox\image\imnoise.m` 的 m 层判定（`:13/:15/:17` 字符串分派、`:19-22` 的 `a>0`），不涉及值转换/内核语义；
2. 修法是在 `:6-11` 的 `arguments` 块加 validator（`type` 用 `mustBeMember` 或显式 `strcmpi` 集）+ `:12` 前加空图像校验，均为纯 m；
3. 与 `spfun` 的差别：spfun 的 char 缺口最终指向 L2（值转换入口）；本单**不涉及** char→数值转换，除非 C7 证明 `imnoise` 的 char 图像路径另有内核依赖。
⚠ 上述 3 条是**静态判断**，未跑真值；真值到手后若发现 MATLAB 的 identifier 在 Rust descriptor 侧（如 `RunMat:imnoise:*`），定层需重议。

---

## §7 未取证 / 禁止

| # | 项 | 为什么没取 |
|---|---|---|
| U1 | C1–C9 九格真值 | M 窗口排队中（Leader 20:50 规则：一个非 compare M 会话，占者先发「我要用 M」） |
| U2 | 两格 WARN 的**实测**桶计数 | 需跑 compare，构建/compare 冻结中，且与 platform 现跑撞车 |
| U3 | `:36-47` clamp 对 uint8 输入的 MATLAB 语义 | 需真值；本轮不加格（180 s 上限） |
| U4 | `descriptive`/`control` 那 4 条的修复归属 | 不在我 L7 面，不介入 |

**禁止**：改 `sparfun.json` / 任何用例期望值；改 `toolbox_compare.mjs`；以「matlab:false 所以不算缺陷」结单；在真值到手前改 `imnoise.m`。

---

## §8 附件三元组

| 文件 | bytes | sha256 | LF | CR |
|---|---|---|---|---|
| `toolbox\image\imnoise.m` | 1,226 | `45C6E4D3D841DF67DE28F731348A41795F3357D196AD646DF5CC9A7E88A7F17C` | 48 | 0 |
| `docs\…\raw\toolbox-report_seg11_image.md` | 40,925 | `A430998F67083EF41F834B58B310753DB25A16236BCC8B7F5C39D394B2FA9A42` | 415 | 0 |
| `docs\…\raw\report_pre_seg13_203655.md` | 40,925 | 同上（**两文件字节相同**） | 415 | 0 |
| `.tmp\scan_accepted_invalid.cjs` | 2,217 | `4F4745EFB369E80487AAA3CF332D4FDB017163A7C98117B3A7AE10AC9905B4A2` | 44 | 0 |
| `.tmp\charconv\accepted_invalid_scan.tsv` | 8,423 | `48F3C03A74080D3F7FC3DF066A525394B5227C36C09891427AB1BC6228DAD316` | 65 | 0 |
| `.tmp\dedupe_accepted_invalid.cjs` | 1,352 | `039530E938C7C387C5D23C50BD202C2F33D17E6D33630688A1F94B16B393ED2C` | 33 | 0 |
| `.tmp\charconv\accepted_invalid_unique.tsv` | 3,931 | `12C10F58ACCFF601F178D4BC4C4074B24FBEE14A99621DE569433EAABEAB527B` | 41 | 0 |
| `.tmp\imnoise\ML_imnoise_truth.m` | 2,563 | 见旁挂 | — | — |

## §9 双侧逐格对照（真值已采，TL 侧同 9 格实跑）

MATLAB 侧：`R2026a\bin\win64\MATLAB.exe -batch`，单次，MS=15,022（180 s 内，未杀进程）；stdout 落 `.bin` 原始字节 830 B / `B218A6B560481A77D461B4A1ED43440C70B00D68098027FD7B7F77DE4DD09DAE` / LF 24 / **CR 24** / 首 4 字节 `43 31 20 62`（= `C1 b`，ASCII）；**编码声明：UTF-8**（依据 `docs\testing\matlab-output-encoding.md`：`-batch` 输出恒 UTF-8；830 B 中含中文，3 字节/字，与 UTF-8 自洽）；stderr `.bin` **0 B**（`E3B0C442…52B855`）⇒ 本进程无 warning 文本。
**exit code 未采集**（我只判了 `WaitForExit` 超时）——`DONE` + stderr 0 B 只能证「未超时被掐、无错误流输出」，**不等于 exit=0**。

TL 侧：冻结 exe `target\artifacts\tensorlab-filename-v2-BB986306-20261209-084436.exe`（**180,847,104 B / `BB986306A5732A154D307AFDEE85AD4931A30773B3AAD7C7F3CA8D8330CD79DE` / mtime 2026-12-09 08:46:12.072**，本轮当场复算）；`run3.cjs imnoise_base`，EXIT=0，stdout 605 B / `F8E8731B111233A1369065BA2D337C4C1642F124DCB2A8E204DE54F49CDB8F85` / LF 19 / CR 0，stderr 15 B / `5C05317C86E1BA8D011E8589B08EFACEF3B1AA131002FF4FB82DD1E799BFE25F`（`[VM 4547.0 ms]`），MS=5,004。

| 格 | MATLAB 原文 | TensorLab 原文 | 判定 |
|---|---|---|---|
| **C1** `imnoise(uint8,'bad')` | `ERR id=images:imnoise:unknownNoiseType` / `msg=无法识别的噪声类型: 'bad'。` | `NOERR class=uint8 size=[4 4]` | **真缺口（accepted_invalid）**：非法噪声类型被当 salt & pepper 正常返回 |
| **C2** `imnoise([],'gaussian')` | `NOERR class=double size=[0 0]` | `NOERR class=double size=[0 0]` | **双侧逐字一致 ⇒ 不是实现缺陷；`imnoise-abnormal-7` 的期望（假定 MATLAB 报错）错了**，WARN 文案「接受了越界输入」随之失真 |
| C3 `imnoise(double,'gaussian')` | `NOERR double [4 4] min=0 max=0.38921224299218393` | `NOERR double [4 4] min=0 max=0.18590889395443427` | 结构一致（`class`/`size`）；数值含随机项，**不可比、不比对** |
| **C4** `imnoise(double,'salt & pepper',0)` | `NOERR double [4 4] **changed=0**` | `NOERR double [4 4] **changed=3**` | **真缺口 D3 实测成立**：16 像素里 TL 改了 **3** 个，MATLAB 改 **0** 个 |
| C5 `… ,1)` | `changed=15 nzero=10 none=6` | `changed=15 nzero=13 none=3` | RNG 不同 ⇒ `nzero/none` 不可比；`changed=15` 相同属巧合，**不作结论** |
| C6 `imnoise(double,'speckle',0.1)` | `NOERR double [4 4] max=0.071651624902737257` | `NOERR double [4 4] max=0.055221792608998073` | 结构一致（随机不可比） |
| **C7** `imnoise('abc','gaussian')` | `ERR id=MATLAB:imnoise:invalidType` / `msg=第 1 个输入, I, 应为以下类型之一: uint8, uint16, double, int16, single` | `NOERR class=double size=[1 3]` + **`vals=1 1 1`**（另跑 `imnoise_probe2`，240 B / `19ADB11613977B46E4DDE54C2C9E7B34A41DF81FA01689AE4A32593F77D6837E` / LF 9） | **真缺口**：char 被按码值当数值吞下（`'a'=97` 等），再被 `:42-44` 的 `v>1 ⇒ 1` 夹成 `[1 1 1]`，**无声道返回** |
| **C8** `imnoise(double,'gaussian',0,-0.01)` | `ERR id=images:imnoise:invalidVariance` / `msg=对于 'gaussian' 噪声，方差必须为非负实数标量。`（**是 error 不是 warning**，stderr 0 B 佐证） | `NOERR class=double` **`isreal=0`** `maxabs=0.27455499649895532` | **真缺口**：负方差 ⇒ `sqrt(-0.01)` 得虚部 ⇒ **静默返回复数矩阵** |
| C9 `imnoise(double,'GAUSSIAN')` | `NOERR double [4 4]` | `NOERR double [4 4]` | 与 C3 成对：**大小写不敏感** ⇒ 现有 `strcmpi` 方向**已正确，不在改动清单** |

### 9.1 补测（TL 侧，不依赖 M）

`imnoise(uint8,'gaussian')`（`imnoise_probe2` P3）→ **`ERR id=plus` / `msg=integer arrays can only be combined with scalar double values`**。
⇒ 即使 C1/C3 之外补了类型校验，**uint8 入参 + gaussian 路径在 TL 上根本走不通**，因为 `I + a + sqrt(b)*randn(sz)` 里 `a` 虽标量、`sqrt(b)*randn(sz)` 是矩阵 ⇒ 触发内核 `plus` 的整型限制。**这是跨层缺口（L2/L3 整型数组与双精度矩阵相加），本单不能修、必须另立单。**
⚠ 同时暴露 identifier 粒度问题：这条错误的 id 就是裸 `plus`（无命名空间、无函数上下文）。

---

## §10 处置分类（本单可做 / 需裁决 / 不可做）

| 类 | 内容 | 处置 |
|---|---|---|
| **本单可修（L7 纯 m）** | **D1**（`type` 白名单校验 ⇒ 对齐 `images:imnoise:unknownNoiseType`）、**D3**（`D==0` 不得回退到 0.05）、**D4**（`b<0` 拒绝 ⇒ 对齐 `images:imnoise:invalidVariance`）、**C7**（`I` 类型白名单 ⇒ 对齐 `MATLAB:imnoise:invalidType`） | 等解冻后改 `imnoise.m`，不动别的 m |
| **不能记成缺陷（双侧一致）** | **C2** `imnoise([],'gaussian')`：ML/TL 同为 `double [0 0]` | `imnoise-abnormal-7` 属**用例期望错**，处置＝改用例期望，**进裁决单待用户批**；本单不改实现、不改用例 |
| **已正确、不动** | **C9** 大小写不敏感（`strcmpi`） | 不进改动清单 |
| **跨层、另立单** | **D5** uint8 入参 + gaussian ⇒ 内核 `plus` 拒绝 `integer array + double matrix`（`§9.1`）。MATLAB 侧 C1 证明 uint8 是合法 `I` 类型（报的是噪声类型错、说明 I 校验已过） | **Leader 21:02 驳回本归因，我撤回**：须先取 MATLAB 的 `uint8([1 2]) + [0.5 0.5]` 一格 —— 若 MATLAB 也报错，则内核正确、缺陷在 `imnoise.m` 自己没用整数安全写法（**仍归 L7 本单**）；只有 MATLAB 不报错才谈得上另立 L2/L3 单。**降级为「待真值」，不当结论**。TL 侧已实测：`uint8([1 2]) + [0.5 0.5]` → `ERR id=plus`；`uint8([1 2]) + 0.5` → `NOERR class=uint8 vals=2 3`（标量双精度合法，与 MATLAB 语义一致） |
| **未取证** | MATLAB `imnoise(uint8,'gaussian')` 的返回值（我只证明 uint8 是合法类型，未采该格返回值）；`d` 取值域 `[0,1]` 之外（如 1.5）的行为 | 需再要一次 M 窗口，本轮不追加 |

### 10.1 「`matlab:false` 掩蔽真实缺陷」的**第二实例**（进 FINAL 用）

- 第一实例：`imnoise-abnormal-6/7` 落 WARN（`:719-721`，成因是 `tl.ok === true`）。
- 第二实例：`imnoise-boundary-4`（`imnoise(A,'salt & pepper',0)`）落 **SKIP**（`未与 MATLAB 对比（无对应函数/工具箱）`，见 `toolbox-report_seg11_image.md:237`），而 **§9 C4 实测 MATLAB 有明确真值（`changed=0`）且 TL 错（`changed=3`）** ⇒ 因 `matlab:false` 被判「不可对照」，**真实数值缺陷被 SKIP 吞掉**。
  - 落点：`tests\toolbox_cases\image.json` 中 `imnoise` 条目的 `matlab` 标记（该函数级 `matlab:false` 使得 3 normal + 2 boundary 全部 SKIP）；用例 id `imnoise-boundary-4`。
  - ⚠ 该条同时说明：`matlab:false` 不等于「MATLAB 没有真值」，只等于「本轮未采」——本单证明 C3/C4/C5/C6/C9 五格**本机都能采到**。

---

## §11 identifier 命名空间：实测（决定 m 侧怎么写 id）

动机：Leader 21:02 要求「**不要硬写 `MATLAB:` 前缀**，命名空间由 session 层重写（`runmat-core\src\session\compile.rs:1275-1283` 只换第一段冒号前）」；而 runtime 报告 `TooManyInputs`/`maxrhs` 分属不同支。**谁重写、重写成什么，只有实测能定。**

TL 侧探测（`run3.cjs imnoise_ns`，EXIT=0，stdout 371 B / `EAB69025836A…`，MS=346）：

| 格 | m 代码 | `e.identifier` 实得 |
|---|---|---|
| P1 | `error('MATLAB:a:b','x')` | `MATLAB:a:b`（**原样**） |
| P2 | `error('images:c:d','x')` | `images:c:d`（**原样，顶层未被替换**） |
| P3 | `error('Control:design:lqr2','x')` | `Control:design:lqr2`（原样） |
| P4 | `error('nosuchns:e:f','x')` | `nosuchns:e:f`（原样） |
| P5 | `error('bareid','x')` | **`RunMat:compatibility:ErrorUnqualifiedIdentifierExtension`**（无冒号被拒） |

**结论（实测级）**：
1. **在 `try/catch` 内读到的 identifier 是原始串，不被重写** —— 门禁（`toolbox_compare.mjs:360-365` 的 `catch err`）读的正是这一路 ⇒ **`expectError.identifier` 可以逐字写 MATLAB 完整 id（含 `images:` 顶层）**，不会出现双重前缀。
2. `compile.rs:1275-1283` 的 `normalize_error_namespace` 确实存在，且 `run.rs:1540-1543` 在每个上层 `run` 的错误路径上调用它；但本探测的 4 个 id **一个都没被改写** ⇒ 该函数作用于**逃逸到会话边界的错误**，对被 m 内 `catch` 住的错误不生效。
3. **未捕获（逃逸到 CLI）时根本不显示 identifier**：`error('images:c:d','boom')` 未捕获，EXIT=1，stderr 34 B 仅 `Error (line 1): boom` + `[VM 37.0 ms]`，**没有 id 文本**。
4. 因此 m 侧写法约束是「**必须带至少一个冒号**」；至于第一段写 `MATLAB` 还是 `images`，对**门禁路径**有意义（逐字对齐需写对），对**CLI 用户**无差别（CLI 不显示）。

---

## §13 收尾 6 格双侧（G1–G6）：定层齐了

MATLAB 侧两次 `-batch`（同一窗口内）：
- `ML_imnoise_tail5`：5 格，MS=14,807，stdout.bin **489 B / `7974405C5CC86D15C1CD690B3EF508DBB5199C54EE46D290FBE6A9B2F2842139` / LF 14 / CR 14（CRLF）/ 首 4 字节 `47 31 20 75`（`G1 u`）/ UTF-8**；stderr.bin 0 B。
- `ML_tail_G6`：1 格，MS=10,370，stdout.bin **58 B / `A5DE029C69F2671256AE0BAC1A8B6B5789A61E36BEAAD7C2B88A1877515A173D` / LF 3 / CR 3（CRLF）**；stderr.bin 0 B。
- **exit code 未采集**（读 `$p.ExitCode` 得空值，不补 0）。
- ⚠ 首跑 G6 因我把换行写进字符串字面量导致 MATLAB 语法错、stdout 0 B/stderr 0 B；**改用 `write_file` 重写脚本后重跑**得上述 58 B 结果，首跑作废、未计入。

TL 侧：`run3.cjs imnoise_tail`，EXIT=0，stdout 717 B / `B10603A6BBC9…`，stderr 15 B（`[VM 3066.0 ms]`），MS=6,957。

| 格 | MATLAB 原文 | TensorLab 原文 | 判定 |
|---|---|---|---|
| **G1** `uint8([1 2]) + [0.5 0.5]` | `ERR id=MATLAB:mixedClasses` / `msg=整数只能与同类的整数或双精度标量值组合使用。` | `ERR id=plus` / `msg=integer arrays can only be combined with scalar double values` | **两侧都拒，但 identifier 不同**（ML `MATLAB:mixedClasses` / TL **裸 `plus`**）——按 K61 属**可观察差异**，**不得写成「行为一致」**。⇒ **D5 不是内核缺口，归 L7**（见 §13.2） |
| **G6** `uint8([1 2]) + 0.5` | `NOERR class=uint8 vals=2 3` | `NOERR class=uint8 vals=2 3` | **完全一致**（值、class 均同） |
| **G2** `imnoise(uint8 4×4,'gaussian')` | `NOERR class=uint8 size=[4 4] min=0 max=99` | `ERR id=plus`（同上文案） | **真缺口，归 L7**：MATLAB 支持 uint8 入参；TL 在 `I + sqrt(b)*randn(sz)` 处被整型加法拒 ⇒ 修法＝m 内先转 double 计算、按原 class 回转。**内核无缺口**（依据见 §13.2 的写死句，**不写成「内核行为与 MATLAB 一致」**——G1 两侧 identifier 不同） |
| **G3** `imnoise(double,'salt & pepper',1.5)` | `ERR id=images:imnoise:invalidNoiseDensity` / `msg=对于 'salt & pepper' 噪声，噪声密度必须为介于 0 和 1 之间(包含两者)的标量。` | `NOERR class=double min=0 max=1 changed=16` | **真缺口**：密度越界被接受（`changed=16` = 16 像素全改） |
| **G4** `imnoise(double,'gaussian','a')` | **`NOERR class=double size=[4 4]`** | `ERR id=RunMat:ArgumentValidationClass` / `msg=Function 'imnoise' argument #3 failed class validation (expected double)` | **TL 过严**：MATLAB 接受 char 作 `a`（char 隐式转数值）。**归族＝char 隐式转数值族，与 `TL-L2-CHAR-IMPLICIT-CONV-FIX` 同源**；TL 的 `arguments` 块 `a double = 0` 在框架层就拒。**修 imnoise 时不许在 m 里再复制一份私有 char→double 转换**（那正是「90 文件 126 处内联私有转换器」又一实例）——要么走统一入口，要么整条挂 CHAR 单一起处理。**属「放开校验」方向，与 D1/D3/D4/D7 的「加校验」相反，须单列不得混改** |
| **G5** `error('bareid','boom')`（catch 内读 `e.identifier`） | `e.identifier` = **空串**；`e.message` = **`bareid`**（第二个实参 `'boom'` **被丢弃**） | `ERR id=RunMat:compatibility:ErrorUnqualifiedIdentifierExtension` / `msg=error: Treating an unqualified leading token as an error identifier is a RunMat extension; enable runmat compatibility mode to use it` | **「MATLAB 接受无冒号 identifier ⇒ TL 过严」不成立**：MATLAB 并未产生 identifier，而是退化成无 id 报错并吞掉 message 实参。准确表述应为「MATLAB：id 空 + 丢第二实参；TL：compat 门显式拒绝」。两者 message 不同，按 K61 属**可观察差异、不判 FAIL，但必须登记**（编号由 Leader 定，见 §13.2(2) 与之并列的另一条） |

### 13.1 对本单修复范围的影响

| 原计划 | 真值后的修正 |
|---|---|
| D1（`type` 白名单）、D3（`D=0` 不回退 0.05）、D4（`b<0` 拒绝）、C7（`I` 类型白名单） | **不变**（C7 的边界：`I` 白名单须含 uint8/uint16/double/int16/single，与 ML 一致） |
| 「D5 跨层」 | **撤销**：**由真值否定一个立项**——见 §13.2；D5 归 L7，修法＝`imnoise.m` 内 uint8/uint16 路径先 `double(I)` 计算、再回转原 class（**G2 是它必须成立的理由**） |
| 未列 | **新增 D7**（G3）：`d` 必须校验 `0 <= d <= 1`；**新增 D8**（G4）：`a` 的 `double` 强类型约束与 MATLAB「接受 char」相反，属放开方向，需单独裁决 |
| 未列 | **G5 不属本单**：无冒号 identifier 的形态差异属 runtime/compat 面，本单不碰 |

### 13.2 三条写死（防止下一轮重开）

**(1) D5 由真值否定一个立项——原文照录，不得软化：**
> G1 两侧都拒（ML `MATLAB:mixedClasses` / TL 裸 `plus`）、G6 两侧值完全一致（`uint8 vals=2 3`）⇒ **内核无缺口**。D5 归 L7，修法在 `imnoise.m` 的 uint8/uint16 路径（先 `double(I)` 算、再回转原 class）。

注意边界：G1 的 identifier 不同**本身就是可观察差异**（K61 类，不判 FAIL），所以这里只能说「两侧都拒」，**不能**说「行为一致」；「内核无缺口」的依据是 G6 的**值与 class 全同**，不是 G1。

**(2) G1 暴露的内部口径矛盾——单独登记（本单不修）：**
> TL 自己的 compat 门**拒绝**无冒号 identifier（G5：`RunMat:compatibility:ErrorUnqualifiedIdentifierExtension`），而 TL 自己的内核却**在吐**无冒号 identifier（G1：裸 `plus`）。同一运行时对「identifier 必须带命名空间」这件事两套口径。

此条与 G5 并列，两条各自独立：G5 = 「ML 未产生 id、TL 显式拒」；本条 = 「TL 内部不一致」。均属 runtime/compat 面，本单不碰，交 Leader 登记编号。

**(3) G4 的归族与修法禁令：**
G4 不是 imnoise 独有的参数校验问题，而是 **char 隐式转数值族**（与 `TL-L2-CHAR-IMPLICIT-CONV-FIX` 同源）。修 imnoise 时**禁止**在 `imnoise.m` 内写私有 `char→double` 转换——那正是「90 文件 / 126 处内联私有转换器」的又一次复制（口径须连正则一起引用：`unsupported input type` 字面量正则 90/126，收紧正则 62/66）。要么走统一入口，要么整条挂 CHAR 单。

### 13.3 表述纪律（本轮自纠）

- G1 行原写「行为一致（都拒）」，**已改**为「两侧都拒，但 identifier 不同，属可观察差异」。原因：id 不同本身是可观察差异，写成「一致」会把差异抹掉。
- G2 行原写「G1 已证明内核行为与 MATLAB 一致」，**已改**为「内核无缺口（依据见 §13.2）」，避免把 G1 的 id 差异当成「一致」。
- exit code：两次 MATLAB `-batch` 均**未采集**（`$p.ExitCode` 读空），已如实记「未采集」，未补 0。

### 13.4 Leader 21:10 裁决落地（D8 / 登记 / 批次纪律 / 验收口径）

**(a) D8 裁「先按现状放开」，三条限定（照录执行）：**
1. **只用公共 `double()`**，不许手写码值转换。m 侧调公共 builtin **不属于**「内联私有转换器」——那条禁令针对 Rust 侧 `ch as u32 as f64` 那 126 处复制，**两者不得混成一条禁令**（此前表述有混同风险，此处更正）。
2. 报告里**必须写「这是局部规避，不是修好了」**，**不得**写成 D8 已解决。
3. **同时把「`arguments` 层对 char 的拒绝」登记为全局缺口**——它不只影响 imnoise：凡 `arguments` 声明为 `double` 而 MATLAB 允许 char 隐式转数值的函数，都在进函数体前被拒。**按全局缺口登记**，不得只写成 imnoise 的一行注释。

**（a-补）假修复边界（numeric-core-lead 21:11 提出，我采纳，必须与本条同处写死）：**
- 共享转换入口**只能**修「实际调用了转换点」的地方。
- imnoise 的 char 是在 `arguments`/**签名校验层**就被拒——那里**根本不调用**转换入口 ⇒ **改共享入口不会让它变通**。
- ⇒ 「放开形参 class」属于**它自己的签名校验**，与「char→double 转换器」必须**分开记**。混记的后果是「入口改好了、imnoise 仍拒」的**假修复**。
- 同族先例（numeric 侧）＝ `fitdist` 的 `map_err(|_\| …)` 把入口错误吞掉，「改入口即全局生效」在同一点不成立。两侧分开记，互为对齐。

**(b) 两条登记项的编号：不自起号。**
- 登记项 1：G5 形态差异（ML：`id` 空 + `'boom'` 被丢；TL：compat 门显式拒绝 `RunMat:compatibility:ErrorUnqualifiedIdentifierExtension`）。
- 登记项 2：TL 内部口径矛盾（compat 门拒无冒号 id ⇔ 内核吐裸 `plus`）。
- **编号由 platform-eng-lead 统一分配**，两条并行序列后续要对账；本文件在拿到号之前一律称「登记项 1/2」。

**(c) 改动批次纪律：方向相反的两类分开提交、分开回归。**
| 批次 | 内容 | 方向 |
|---|---|---|
| 批次 A（收紧） | D1 `type` 白名单、D3 `D=0` 不回退、D4 `b<0` 拒绝、D7 `0<=d<=1`、G2 uint8 路径、G3 密度校验 | 加校验 |
| 批次 B（放开） | D8/G4 `arguments` 层 char | 减校验 |

理由：两类混在一次提交里，回归一旦变化就**分不清是谁造成的**——与「改前==改后先当缺陷查」同族。

**(d) 解冻后 imnoise 验收口径：**
- **同一 exe 改前/改后双跑**，逐格给：`C1 / C7 / C8 / D3 / G2 / G3 / G4`。
- 另加 **C9 必须逐字节不变**（「已正确」对照格，动了即说明改过头）。
- **C2 的用例期望不许动**（`imnoise-abnormal-7` 期望改正待用户批，本单不改 json）。

### 13.5 登记项正式编号与复现卡（platform-eng-lead 21:13 分配，不共号）

序列：`K62`（输出个数前置校验，runtime）/ `K63`（char 归一策略适用边界，numeric）/ 本单三条如下。**顺序不得记反**。

#### K64 — `error` 无冒号 identifier 的形态差（原「登记项 1」，G5）

**最小复现（MATLAB，可粘贴进 m 或 `-batch`）**
```matlab
try
  error('bareid', 'boom');
  fprintf('  NOERR unexpected\n');
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end
```
TensorLab 侧同一段脚本即可（m 内 `try/catch`，经冻结 exe 执行）。

**两侧原文逐字**
| 侧 | identifier | message |
|---|---|---|
| MATLAB R2026a | `ERR id=`（**空串**） | `msg=bareid`（第二实参 `'boom'` **被丢弃**，未出现在 message 中） |
| TensorLab（冻结 exe `BB986306…79DE`） | `ERR id=RunMat:compatibility:ErrorUnqualifiedIdentifierExtension` | `error: Treating an unqualified leading token as an error identifier is a RunMat extension; enable runmat compatibility mode to use it` |

判读方式：`catch` 内直接 `fprintf` 打印 `e.identifier` / `e.message`，**非肉眼判读**。
结论口径：ML 未产生合格 id、TL 显式拒绝 ⇒ 按 K61 属**可观察差异、不判 FAIL，但必须登记**；**不得**写作「TL 比 ML 严」。

#### K65 — TL 内部口径矛盾（原「登记项 2」，G1）

**最小复现**
```matlab
try
  v = uint8([1 2]) + [0.5 0.5];
  fprintf('  NOERR class=%s vals=%.17g %.17g\n', class(v), double(v(1)), double(v(2)));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end
```
**两侧原文逐字**
| 侧 | identifier | message |
|---|---|---|
| MATLAB R2026a | `MATLAB:mixedClasses` | `整数只能与同类的整数或双精度标量值组合使用。` |
| TensorLab | **`plus`（无命名空间）** | `integer arrays can only be combined with scalar double values` |

矛盾点：本条 TL 输出与 **K64 的 TL 输出**（`RunMat:compatibility:ErrorUnqualifiedIdentifierExtension`）并列即成立——同一运行时，compat 门**拒绝**无冒号 id，内核却**在吐**无冒号 id。
附带（不作为本条证据，仅登记）：K61 视角下 identifier 不同**本身就是可观察差异**，故本条两侧「都拒」**不可**写成「行为一致」。

#### K66 — `arguments` 声明层拒 char（原「登记项 3」，全局缺口，G4）

**最小复现**
```matlab
A0 = reshape(uint8(0:15), 4, 4);
Ad = double(A0) / 255;
try
  J = imnoise(Ad, 'gaussian', 'a');
  fprintf('  NOERR class=%s size=%s\n', class(J), mat2str(size(J)));
catch e
  fprintf('  ERR id=%s\n  msg=%s\n', e.identifier, e.message);
end
```
**两侧原文逐字**
| 侧 | 输出 |
|---|---|
| MATLAB R2026a | `NOERR class=double size=[4 4]`（判读方式：`class(J)` 与 `mat2str(size(J))` 打印，**非肉眼**；`'a'` 被隐式转成 `97`） |
| TensorLab | `ERR id=RunMat:ArgumentValidationClass` / `msg=Function 'imnoise' argument #3 failed class validation (expected double)` |

**K66 正文必须原样收录的一句（platform 要求，定稿）**
> 该层（`arguments`/签名校验层）**不调用**共享转换入口 ⇒ `TL-L2-CHAR-IMPLICIT-CONV-FIX` **改好了也不会让这些函数变通**，属**假修复**风险；「放开形参 class」属该函数**自身签名校验**，与「char→double 转换器」必须**分开记**。与 **K63**（char 归一策略适用边界）为同一病根的两头，分开登记但须互相看见。

**证据锚点（全部「toolbox-lead 自报级，platform 未复算」）**

| 文件 | bytes | sha256 | LF | CR |
|---|---|---|---|---|
| `.tmp\imnoise\ML_imnoise_tail5.m`（G1–G5 脚本） | 1,335 | `F8E633828A9678878484AEAA9121A3D2F43492B8686B125FFAD0E36EADF477C2` | 45 | 0 |
| `.tmp\imnoise\ML_imnoise_tail5.stdout.bin`（UTF-8，首 4 字节 `47 31 20 75`） | 489 | `7974405C5CC86D15C1CD690B3EF508DBB5199C54EE46D290FBE6A9B2F2842139` | 14 | **14（CRLF）** |
| `.tmp\imnoise\ML_imnoise_tail5.stderr.bin` | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 0 | 0 |
| `.tmp\imnoise\TL_imnoise_tail.m`（同五格） | 1,571 | `64017F3A04E9A747D8CCAB486EC6FDB377EED081E42D3E8BB6086F7257B36848` | 53 | 0 |
| `.tmp\streams\imnoise_tail.stdout.txt` | 717 | `B10603A6BBC92008CBD186009CC4B6E9F9A2A5F5C1E66564B500C73643DD6F71` | 17 | 0 |
| `.tmp\streams\imnoise_tail.stderr.txt`（内容为 `[VM …ms]` 前缀） | 15 | `57E56BB635D575864515748ADE305827ABB6E7957B194AFFC809381C2E590917` | 1 | 0 |
| `.tmp\streams\imnoise_tail.exit.txt` | 2 | `9A271F2A916B0B6EE6CECB2426F0B3206EF074578BE55D9BC94F6F3FE3AB86AA` | 1 | 0 |

> stderr 15 B 已核：`[VM 3066.0 ms]` = 4+4+1+1+5 = 15 B，即 4 位耗时，**不是误差**；整行字节不可作判据（位数随耗时漂移）。

---

## §14 附件三元组（含 §9 / §13 新增文件）

| 文件 | bytes | sha256 | LF | CR |
|---|---|---|---|---|
| `.tmp\imnoise\ML_imnoise_truth.m` | 2,563 | `CD603ED4CD56B11795F34D50BCEE08C00CE38A151E66C1BCFF8653D04387865E` | 78 | 0 |
| `.tmp\imnoise\ML_imnoise_truth.stdout.bin`（UTF-8） | 830 | `B218A6B560481A77D461B4A1ED43440C70B00D68098027FD7B7F77DE4DD09DAE` | 24 | 24 |
| `.tmp\imnoise\ML_imnoise_truth.stderr.bin` | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` | 0 | 0 |
| `.tmp\imnoise\TL_imnoise_baseline.m` | 2,419 | `0DAF4B4D6ABB6D35686C60E9B25BFB20A0EF0B3B1ED1AD393F7BE9420E22D618` | 78 | 0 |
| `.tmp\streams\imnoise_base.stdout.txt` | 605 | `F8E8731B111233A1369065BA2D337C4C1642F124DCB2A8E204DE54F49CDB8F85` | 19 | 0 |
| `.tmp\streams\imnoise_base.stderr.txt` | 15 | `5C05317C86E1BA8D011E8589B08EFACEF3B1AA131002FF4FB82DD1E799BFE25F` | 1 | 0 |
| `.tmp\streams\imnoise_base.exit.txt` | 2 | `9A271F2A916B0B6EE6CECB2426F0B3206EF074578BE55D9BC94F6F3FE3AB86AA` | 1 | 0 |
| `.tmp\imnoise\TL_imnoise_probe.m` | 1,001 | `3B2F4EADE1C10AA794EF91DA0DEA34CAB3A213D818E5241B9591DDF4D974F091` | 30 | 0 |
| `.tmp\streams\imnoise_probe2.stdout.txt` | 240 | `19ADB11613977B46E4DDE54C2C9E7B34A41DF81FA01689AE4A32593F77D6837E` | 9 | 0 |
| `.tmp\streams\imnoise_probe2.stderr.txt` | 15 | `034937BDB835BCD233A6CBFC43D643F2FC6566A3DF9B11F8EE46BB604FF0ADB6` | 1 | 0 |
| `.tmp\streams\imnoise_probe2.exit.txt` | 2 | `9A271F2A916B0B6EE6CECB2426F0B3206EF074578BE55D9BC94F6F3FE3AB86AA` | 1 | 0 |
| `target\artifacts\tensorlab-filename-v2-BB986306-20261209-084436.exe` | 180,847,104 | `BB986306A5732A154D307AFDEE85AD4931A30773B3AAD7C7F3CA8D8330CD79DE` | —（二进制，LF/CR 不适用） | — |

> 本文件自身三元组落旁挂 `raw\EVIDENCE.triple.txt`。

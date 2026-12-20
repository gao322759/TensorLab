# TL-L2-CPLX-INV-INF — 真值补齐 第 1 批（K1 / f32 / 多元素张量）

> **只读取证**：未改任何实现、未改用例、未改尺子、未进构建窗。
> 被测侧只运行既存锚，**未改 `target` 任何内容**（PRE/POST 三元组一致，见 §0）。
> 单元目录：`docs\review\2026-12-11-l2-cplx-inv-inf\truth\`
> 采集窗口：2026-12-11 10:27:56 – 10:35:11（+08:00）
> 单据状态：`TL-L2-CPLX-INV-INF` 保持 `in_progress`，真值补齐但**未进实现**。

---

## 0 口径与两侧锚

| 项 | 值 |
|---|---|
| TL 侧锚 | `F:\软件开发\TensorLab\target\debug\tensorlab.exe`；**180,838,400 B** / **`DC623D4CF064D9769260CA51EB033F1C5DB7161D95C5B01D9B807BA74B8D4DA1`** / mtime **2026-12-11 09:38:05.003** |
| TL 锚 PRE/POST | 跑前 10:28:4x 与跑后 10:35:1x 两次独立重算：bytes / sha256 / mtime **三项全等** ⇒ 锚未被本次取证改动 |
| 真值侧 | `D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe`，`MATLAB_VERSION=26.1.0.3203278 (R2026a)`（每份 `.out` 第 2 行原文打印） |
| MATLAB `-sd` | `%TEMP%\mlprobe`（本次由环境展开为 8.3 短名纯 ASCII 路径 `f:\软件开发\UAVWAL~1\TMP_US~1\mlprobe`，**未触发坑 89**；两组各 `EXIT=0`、`ERR` 0 字节） |
| 编码 | MATLAB 侧一律 `StandardOutputEncoding=UTF8` + `StandardErrorEncoding=UTF8`（`ProcessStartInfo` 显式设定）；回写用 `UTF8Encoding($false)`（无 BOM） |
| `±0` 判据 | **双判**：①`1/real(y)` 得 `-Inf` 才算 `-0`；②`typecast(real(y),'uint32')` 双字给全 64 位（见 §5）。`%.17g` 打印的 `0` **不作证据** |
| TL 现值栏 | **不是真值**。每格标「TL 现值 @ r13 锚 180,838,400 B / `DC623D4C…` / 09:38:05.003」 |

---

## 1 交付物与三元组

### 1.1 探针源（两侧同 tag 同口径）

| 文件 | bytes | sha256 |
|---|---|---|
| `inv_probe_k1.m`（ML 第 1 组） | 1,123 | `D907EB5551CC609449C05148B5F8235833B1177B45D68AD523AD76D996BC40CC` |
| `inv_probe_k1_tl.m`（TL 第 1 组） | 2,683 | `E8F9F9B746A2C765048F2B89F0DA85E45852C2C157BC26364ACE11E18154CB65` |
| `inv_probe_f32_tensor.m`（ML 第 2/3 组） | 1,706 | `26AEB05B18ACF9FFC5AA2DE2A64A6A0ECC3FAB62377A2C71769F8D95FD617776` |
| `inv_probe_f32_tensor_tl.m`（TL 第 2/3 组） | 1,697 | `325D39DBD2525E9E83803D85C6979815D4F0F3C27C17A3AC02DC1878292A437B` |
| `_tl_typecast_probe.m`（单引号负控） | 464 | `80681AD4811760243AA8F2905598BAE4B28DDA16E675798E451C093E7ED7FD08` |
| `_tl_bitcheck.m` / `_ml_bitcheck.m`（uint64 位级） | 914 / 806 | `671C9BFF10F1F4C3AECBDFFBC0F395086C85CC834268184C1501A95935059623` / `2AC5CF71072E504E5ADAFB110DB4BDAED9371A1C7458C2E5CBCCB9BA2AA36B5C` |
| `_tl_bit32.m` / `_ml_bit32.m`（**uint32 双字位级，精确**） | 1,131 / 1,050 | `D80E6BA87F590503BA0FB5483A4AEFD38577776EAA53CFE66A174D620B190D1C` / `84F97ADB1EDB6A120EF23B76F6E1BA45DFBCF3B8B2CA47A939074C0CF5AFF593` |
| `_tl_realpath.m`（TL 实数路径现值） | 836 | `02B713302455C41D386EB4D2596686491FDC6DBBDBD8CEAA55059A1292230755` |
| `_tc_uint32.m` / `_tc_int32.m` / `_tc_int64.m` / `_tc_single.m`（类型名负控 4 件） | 97/94/94/97 | `3387FCB88DC5FE118B75C62A407AE02734F641342EB1957DF8E41E4711A6B744` / `0226F311569034F8547E285EE35DF861F9605AED5D8CDAF05A79BDFBABB9C0E4` / `C4131E9A65B62DB4C572A20E70CF59B49D1940E6E18E3841C59B44C04F1E1676` / `2F013D781BFA411E21BD05C7AC82614F62D3C1AE4B205533E64BF2A23B763827` |
| `_tc_dq_uint64.m`（双引号正控） | 96 | `C384DE508A3D977148F61D5B348E574ECD212183F5411E3586796B599BD1FF63` |

### 1.2 输出件（每格三件齐全 `.m`/`.out`/`.err`）

| 文件 | bytes | LF | CR | sha256 |
|---|---|---|---|---|
| `ml_inv_probe_k1.out.txt` | 1,353 | 15 | 15 | `D2AC8CDD42156CCB6E30722481C89DAAFD0DCA77ABED7589E7D73FCB80F20676` |
| `ml_inv_probe_k1.err.txt` | 0 | 0 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` |
| `ml_inv_probe_f32_tensor.out.txt` | 604 | 13 | 13 | `931D5399EF501AC1E5E9FC362CD34BBB24E1160206BBF73A51FB549038BCA66D` |
| `ml_inv_probe_f32_tensor.err.txt` | 0 | 0 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` |
| `tl_inv_probe_k1.out.txt` | 1,113 | 14 | 0 | `4854473FF8D95F734D9C12D05ACD24941F998D37E1DFD0EEB13AE8526508A23D` |
| `tl_inv_probe_k1.err.txt` | 13 | 1 | 0 | `32B71CE1987BBB5273A9088DADEB0ADAB39FE840BF2209A3A0646DCBD9FAD21B` |
| `tl_inv_probe_f32_tensor.out.txt` | 496 | 12 | 0 | `DF27255BF8EDB60777E7DD8524E01720795BD2105DCE69239B37BF632F3DF07C` |
| `tl_inv_probe_f32_tensor.err.txt` | 13 | 1 | 0 | `459244FE64756E49AA67894E0F83BE7ADBC897FB3EFEABF89E56DFE30F83F1A4` |
| `ml_bit32.out.txt` | 334 | 10 | 10 | `CD5A01ADD146F6D5061F2FD942490AED77C5AE6C60747000DA033CE79D5EB7FC` |
| `tl_bit32.out.txt` | 252 | 10 | 0 | `7ABCEA9409299E05DE5B6FB46B6A6D29AB2BFFD986E5DE5185B38CD0C988A173` |
| `tl_bit32.err.txt` | 14 | 1 | 0 | `443FA1691C6EEEF9B7E7A81F785936166D056C69F4E200CD57EC78900C9AD42F` |
| `ml_bit32.err.txt` | 0 | 0 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` |
| `tl_realpath.out.txt` | 299 | 7 | 0 | `6FB46AFA1191BBAD95402F02148D84CC4581961274786661DA476A39B7209CC1` |
| `tl_realpath.err.txt` | 14 | 1 | 0 | `3CF3F763D210498C645F3A6E7604DEE1922EEF5262E379EB774FE06E277B6FCE` |
| `ml_bitcheck.out.txt` | 273 | 10 | 10 | `0ECA9D6457EDEE20CBC9CF7B75F678E1721F024A36948D726D16F93E0D7C8C26` |
| `ml_bitcheck.err.txt` | 0 | 0 | 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855` |
| `tl_bitcheck.out.txt` | 191 | 10 | 0 | `FFF618050434D701AA2927F10752F42E8D8A71FDFAEACDF38D7DE7A4F8B3FC3D` |
| `tl_bitcheck.err.txt` | 13 | 1 | 0 | `76B6DD172517C988637FD0FA604CC59A3F86DBF8D768CC2524AC9DEC7DD0A16A` |
| `_tc_uint32.err.txt` | 89 | 2 | 0 | `2EAAC307E96B6E55D0C70FC06959E9DCE978BCB8BBF95E7569BE9398CE6B9AC6` |
| `_tc_int32.err.txt` | 89 | 2 | 0 | `74ECC66AE2381EBF4E945EA891066C518783DA9B407E5B159570ABAA5E7E80C8` |
| `_tc_int64.err.txt` | 89 | 2 | 0 | `57A1E226703192AB6557843836D958FE0CDE513E9368BA1EBED796DDE0764CB6` |
| `_tc_single.err.txt` | 89 | 2 | 0 | `7B4F176DD5B997C076036CF844022D31A56F5945CAF56B16657E5B966C1DD157` |
| `tl_typecast.err.txt` | 89 | 2 | 0 | `1C6B31B34D916ABBDC14A9CEEA73FF2248C84D6422857F02A88427B920657140` |
| `_tc_dq_uint64.out.txt` | 52 | 2 | 0 | `88ED64259D7DC16D0824DCA16946D5134C09B963C1B59C529E543237501209AF` |

> **口径说明**：`LF` = 0x0A 计数；`CR` = 0x0D 计数；行数（口径 B）= `LF+1`（无尾换行文件另行标注）。MATLAB 侧 `.out` 带 CR（CRLF），TL 侧 `.out` 为纯 LF —— **两侧换行风格不同是正常现象，不是内容差异**，逐字比较前必须去 CR。
> **TL 侧 `.err` 非空是正常**：TL 每次运行把 `[VM nn.n ms]` 计时行写 stderr（例：`tl_inv_probe_k1.err.txt` 内容即 `[VM 71.0 ms]`），**`EXIT=0` 且 `.out` 有 `PROBE_END` 行即视为成功**。

### 1.3 调用命令行原文（可复现）

```
MATLAB 侧（两组各一次）：
"D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" -sd "<%TEMP%>\mlprobe" -batch inv_probe_k1
"D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" -sd "<%TEMP%>\mlprobe" -batch inv_probe_f32_tensor
  → EXIT=0 / EXIT=0，stderr 各 0 字节
TL 侧（三次）：
"F:\软件开发\TensorLab\target\debug\tensorlab.exe" run "<docs\review\2026-12-11-l2-cplx-inv-inf\truth>\inv_probe_k1_tl.m"
  → EXIT=0，stdout 1,113 B（14 行），stderr = "[VM 71.0 ms]"
"…\tensorlab.exe" run "<…>\inv_probe_f32_tensor_tl.m"      → EXIT=0，stdout 496 B，stderr = "[VM 74.0 ms]"
"…\tensorlab.exe" run "<…>\_tl_bit32.m" / _tl_realpath.m   → EXIT=0
```

---

## 2 第 1 组：K1（double 复数、虚部恰为 0）—— 12 格

**结论先行：`im == 0` 时 R2026a 的输出与实数路径逐位相同**（`Z5≡Z6`、`Z11≡asin(Inf)`、`Z12≡atanh(Inf)` 三对照可证），并且**当结果为实数时 MATLAB 会折叠成 real（`isreal=1`、`class=double`）**。

| tag | 表达式 | R2026a 真值（原文） | TL 现值 @r13 锚（原文） | 判定 |
|---|---|---|---|---|
| Z1 | `asin(complex(-0,0))` | `re=-0 im=0 invre=-Inf isreal=1 class=double`；位模式 `hi=0x80000000 lo=0x00000000` ⇒ **-0** | `re=0 im=0 invre=Inf isreal=0 class=double`；位模式 `hi=0 lo=0` ⇒ **+0** | **不符**（符号位 + 类型） |
| Z2 | `asin(complex(0,0))` | `re=0 im=0 invre=Inf isreal=1 class=double` | `re=0 im=0 invre=Inf isreal=0` | 值**同** / `isreal` 异 |
| Z3 | `asin(complex(1e-16,0))` | `re=9.9999999999999998e-17`，位模式 `hi=1016910514 lo=2547550652`（= `1e-16` 的位模式 `0x3C9CD2B297D889BC`，**与输入逐位相同**） | `re=0`，位模式 `hi=0 lo=0` | **不符** |
| Z4 | `asin(complex(-1e-16,0))` | `re=-9.9999999999999998e-17`，`hi=3164394162 lo=2547550652`（`0xBC9CD2B297D889BC`） | `re=0`，`hi=0 lo=0` | **不符** |
| Z5 | `asin(complex(2,0))` | `re=1.5707963267948966 im=-1.3169578969248166 isreal=0` | 同左 | **符** |
| Z6 | `asin(2)`（实参对照） | `re=1.5707963267948966 im=-1.3169578969248166 isreal=0` | 同左 | **符**（且与 Z5 相同 ⇒ 复/实同路） |
| Z7 | `atanh(complex(-0,0))` | `re=-0 im=0 invre=-Inf isreal=1`；`hi=0x80000000` | `re=0 invre=Inf isreal=0`；`hi=0` | **不符** |
| Z8 | `atanh(complex(1e-16,0))` | `re=9.9999999999999998e-17`，`hi=1016910514 lo=2547550652` | `re=0 hi=0 lo=0` | **不符** |
| Z9 | `atanh(complex(-1e-16,0))` | `re=-9.9999999999999998e-17 im=0 isreal=1` | `re=0 isreal=0` | **不符** |
| Z10 | `atanh(complex(2,0))` | `re=0.54930614433405489 im=**+**1.5707963267948966 isreal=0` | `re=0.54930614433405489 im=**-**1.5707963267948966` | **不符（虚部符号反）** |
| Z11 | `asin(complex(Inf,0))` | `re=1.5707963267948966 im=-Inf isreal=0`（= `asin(Inf)`） | `re=NaN im=NaN` | **不符** |
| Z12 | `atanh(complex(Inf,0))` | `re=0 im=1.5707963267948966 isreal=0`（= `atanh(Inf)`） | `re=NaN im=NaN` | **不符** |

### 2.1 与 TL 实数路径的对照（关键补充取证）

`_tl_realpath.m`（同一 r13 锚）实跑：

| tag | TL 实数路径现值 | 与 R2026a 真值 |
|---|---|---|
| R1 `asin(1e-16)` | 位模式 `hi=1016910514 lo=2547550652`（`isreal=1`） | **逐位相同**（= Z3 真值） |
| R2 `asin(-0)` | `hi=0x80000000 lo=0`（`isreal=1`） | **逐位相同**（= Z1 真值） |
| R3 `atanh(1e-16)` | `hi=1016910514 lo=2547550652` | **逐位相同**（= Z8 真值） |
| R4 `atanh(-0)` | `hi=0x80000000 lo=0` | **逐位相同**（= Z7 真值） |
| R5 `asin(Inf)` | `re=1.5707963267948966 im=-Inf isreal=0` | **相同**（= Z11 真值） |
| R6 `atanh(Inf)` | `re=0 im=1.5707963267948966 isreal=0` | **相同**（= Z12 真值） |

⇒ **「`im == 0` ⇒ 前置分流到实数路径」在 6/6 个点上逐位达标，不需要任何容差**；K1 的偏差全部产生在复数路径上，且由 `zero_small` 与 `num_complex` 直调共同造成。**此条只作实现预判，不改代码。**

---

## 3 第 2 组：single（f32）复数 —— 4 格

| tag | 表达式 | R2026a 真值（原文） | TL 现值 @r13 锚（原文） | 判定 |
|---|---|---|---|---|
| S1 | `asin(complex(single(0),single(Inf)))` | `xcls=single ycls=single re=0 im=Inf invre=Inf` | `xcls=single ycls=single re=NaN im=NaN` | **不符** |
| S2 | `atanh(complex(single(0),single(Inf)))` | `xcls=single ycls=single re=0 im=1.5707963705062866` | `re=NaN im=NaN` | **不符** |
| S3 | `asin(complex(single(0),single(1e16)))` | `xcls=single ycls=single re=0 im=37.534507751464844` | `re=NaN im=Inf` | **不符**（`im` 量级错：`Inf` vs `37.53`） |
| S4 | `atanh(complex(single(0),single(1e16)))` | `xcls=single ycls=single re=0 im=1.5707963705062866` | `re=0 im=1.5707963705062866` | **符** |

**f32 结论**：`class` 保持 single（两侧一致）；**f32 是独立闭包**已经由 S3≠S1 的行为差异与 S4 单独正确印证；**S4 是 f32 侧的零变化护栏格**（f32 修法落地后必须保持 `re=0 im=1.5707963705062866`）。

---

## 4 第 3 组：多元素复数张量（double）—— 2 案例 / 4 点

| tag | 表达式 | R2026a 真值（原文） | TL 现值 @r13 锚（原文） | 判定 |
|---|---|---|---|---|
| T1 | `asin([complex(0,Inf) complex(0,-Inf)])` | `numel=2 sz=1x2 cls=double`；`e1 re=0 im=Inf`；`e2 re=0 im=-Inf`；两者 `invre=Inf` ⇒ `re` 精确 `+0` | `numel=2 cls=double`；`e1 re=NaN im=NaN`；`e2 re=NaN im=NaN` | **不符（2/2 元素）** |
| T2 | `atanh([complex(0,Inf) complex(0,-Inf)])` | `numel=2 sz=1x2 cls=double`；`e1 re=0 im=1.5707963267948966`；`e2 re=0 im=-1.5707963267948966` | 各元素 `re=NaN im=NaN` | **不符（2/2 元素）** |

**张量结论**：张量侧与标量侧**同病**（不是标量独有），且 MATLAB 侧逐元素独立求值、`re` 精确 `+0`、`im` 保留 `±Inf/±π/2` 符号对称。TL 侧 `numel`/`class` 维度一致，只有元素值错。

---

## 5 位级方法自证（`typecast`）—— 结论：**位级可得，但必须用 uint32 双字**

| 探针 | 结果 | 判定 |
|---|---|---|
| `typecast(1.5,'uint64')`（单引号） | `EXIT=1`，stderr 原文：`Error (line 1): typecast: invalid argument: newtype must be a string scalar` | **不可用** |
| `'uint32' / 'int32' / 'int64' / 'single'` 四型（单引号，各一件独立文件） | 四件**全部**同一错误原文（`_tc_*.err.txt` 89 B 各一） | **单引号路径整体不可用** |
| `typecast(1.5,"uint64")`（**双引号**） | `TC dq uint64 x=1.5 -> 4.6094342186137e+18`，`EXIT=0` | **可用** |
| 位级自证（两侧同口径） | `TC_A_0 = 0`；`TC_B_neg0 = 9223372036854775808`（`0x8000000000000000`）；`TC_C_1p5 = 4609434218613702656`（`0x3FF8000000000000`）；`TC_D_cls = uint64` | **uint64 位模式可取，且值精确** |
| **陷阱**：`fprintf('%.0f', typecast(x,"uint64"))` | MATLAB 侧打印 `4367597403136100864`，而 `1e-16` 的真实位模式是 `4367597403136100796`（差 **68**）；该打印值是 512 的整数倍 ⇒ **`%.0f` 把 uint64 走了 double，>2^53 丢精度** | **不可用** |
| **正解**：`typecast(x,"uint32")` 双字（`lo=p(1)`、`hi=p(2)`，均 < 2^32 精确） | 两侧自证完全一致：`1.5 → lo=0 hi=1073217536`；`-0 → lo=0 hi=2147483648`；`1e-16 → lo=2547550652 hi=1016910514`（`0x3C9CD2B297D889BC`，与 PowerShell `DoubleToInt64Bits` 独立核对一致） | **位级判据采用此形态** |

### 5.1 位级对照（`im==0` 五格，`real(y)` 的 uint32 双字）

| tag | R2026a | TL 现值 @r13 锚 | 逐位 |
|---|---|---|---|
| BZ1 `asin(complex(-0,0))` | `lo=0 hi=2147483648` ⇒ `-0` | `lo=0 hi=0` ⇒ `+0` | **异** |
| BZ2 `asin(complex(0,0))` | `lo=0 hi=0` | `lo=0 hi=0` | **同** |
| BZ3 `asin(complex(1e-16,0))` | `lo=2547550652 hi=1016910514` | `lo=0 hi=0` | **异** |
| BZ4 `asin(complex(-1e-16,0))` | `lo=2547550652 hi=3164394162` | `lo=0 hi=0` | **异** |
| BZ7 `atanh(complex(-0,0))` | `lo=0 hi=2147483648` | `lo=0 hi=0` | **异** |
| BZ8 `atanh(complex(1e-16,0))` | `lo=2547550652 hi=1016910514` | `lo=0 hi=0` | **异** |

---

## 6 `zero_small` 现状登记（只登记，不修）

- 位置：`third_party\runmat\runmat-runtime\src\builtins\math\trigonometry\asin.rs:396-402`、`atanh.rs:409`；阈值 `asin.rs:32|const ZERO_EPS: f64 = 1e-12;`、`atanh.rs:29|const ZERO_EPS: f64 = 1.0e-12;`。
- **现状（TL，r13 锚 180,838,400 B / `DC623D4C…` / 09:38:05.003）：`-0 → +0`、`±1e-16 → 0`**（Z1/Z3/Z4/Z7/Z8/Z9 实测 + BZ1/BZ3/BZ4/BZ7/BZ8 位级实测）。
- 按 R2026a「`re` 须精确 `+0`」以外的情形（即 `im==0` 时应保留 `-0` 与 `±1e-16` 的符号与量级）而言，上述现状与真值**逐位不符**。
- **本项属本单明确不修项**；真正实现改动时须以「`-0` 输入与 `1e-16` 输入行为逐位不变」为反证格（本节 §5.1 已提供现成的位级基线，两侧同口径）。

---

## 7 汇总

| 组 | 格/点 | 完全一致 | 值同·类型异 | 不符 |
|---|---|---|---|---|
| 第 1 组 K1（double，im==0） | 12 格 | 3（Z5、Z6、Z10 除虚部符号外…见注） | 1（Z2） | 9 |
| 第 2 组 single（f32） | 4 格 | 1（S4） | 0 | 3 |
| 第 3 组 张量（double） | 4 点 | 0 | 0 | 4 |
| **合计** | **20 点** | **3**（Z5、Z6、S4） | **1**（Z2） | **16** |

> 注：Z10 计入「不符」——`re` 相同但 `im` 符号相反（`-π/2` vs `+π/2`），故不是「完全一致」。上表「完全一致=3」已排除 Z10。

**不符格清单（16 点）**：Z1、Z3、Z4、Z7、Z8、Z9、Z10、Z11、Z12、S1、S2、S3、T1_e1、T1_e2、T2_e1、T2_e2；另 Z2 为「值同 / `isreal` 异」。

---

## 8 本批新增发现（需要 Leader 裁决的 4 条）

1. **K1 有真值且可预判**（推翻 `LOCALIZE-INV-INF.md` 中「K1 无真值、不能预判」的登记）：`im==0` 时 R2026a 输出 = 实数路径结果，**逐位相同**（Z5≡Z6、Z11≡`asin(Inf)`、Z12≡`atanh(Inf)`、BZ1–BZ4/BZ7/BZ8 六点位级）。K1 不再属「无真值」类。
2. **新缺陷 Z10（与 Inf 无关）**：`atanh(complex(2,0))` 的虚部符号与 R2026a 相反（TL `-1.5707963267948966`，ML `+1.5707963267948966`）；`re` 一致。**若实现只按「带 `±Inf` 才特判」动手，会漏掉这一格**；反之，若按「`im==0` 一律分流到实数路径」，该格自然正确（实数路径 `atanh(2)` 的 `im` 需再实测确认，本批未取）。
3. **类型面独立差异**：R2026a 在结果为实数时折叠为 real（`isreal=1`、`class=double`），TL 保持 complex（`isreal=0`）。影响 Z1/Z2/Z7/S1... 的「类型」列；**是否纳入本单口径需 Leader 裁定**（本批仅登记，不擅自扩大范围）。
4. **位级判据必须用 `typecast(x,"uint32")` 双字**，且 `typecast` 第二参**只能双引号 string**（单引号 char 四型全被拒，原文 `newtype must be a string scalar`）；`fprintf('%.0f', uint64)` **会经 double 丢精度**（实测偏差 68，落在 512 倍数上）——**这两条是坑，须入库**（建议入坑志）。

---

## 9 未覆盖 / 明确边界

1. **K4（大有限非轴向复数，如 `asin(1e16+1e16i)`）本批未测** —— 仍无真值，禁猜。
2. **F5 推导依据（`asin(Inf+Inf·i)=π/4+Inf·i`）本批未取** —— 仍只有既有真值、无推导。
3. **`num_complex` 内部先产 NaN 的那一项**仍未逐行核；本批只给出「输入分类 + 输出真值 + TL 现值」三层，未做位级归因。
4. **Z10 的实数路径对照未取**（`atanh(2)` 在 TL 实数路径的 `im` 符号）—— 已列入下一批最小增量。
5. **f32 张量、`GpuTensor` 复数路径**本批未测（GPU 侧按静态分流依据全回落实数路径，未实跑）。
6. **`isreal` 折叠规则**只证了 12 个 K1 点 + 4 个 f32 + 4 个张量点，**不是全函数通用规则**。

---

## 10 复现步骤（逐条可重跑）

1. 校验锚：`Get-FileHash target\debug\tensorlab.exe -Algorithm SHA256` ⇒ 必须 `DC623D4C…B8D4DA1`，bytes 180,838,400，mtime 09:38:05.003。
2. MATLAB 侧：把 `inv_probe_k1.m`、`inv_probe_f32_tensor.m`、`_ml_bit32.m`、`_ml_bitcheck.m` 复制到 `%TEMP%\mlprobe`（**8.3 短名或纯 ASCII 路径**；**脚本名不得以 `_` 开头**，见 §11），用 `-sd` 指向该目录、`-batch <脚本名>` 运行，`StandardOutputEncoding=UTF8` 抓取。
3. TL 侧：`tensorlab.exe run "<truth 目录>\<探针>.m"`，抓 stdout/stderr，检查 `.out` 末行 `PROBE_END` / `BIT32_END` / `REALPATH_END`。
4. 位级比较：两侧都取 `typecast(x,"uint32")`（MATLAB 侧用 `'uint32'`）的 `p(1)/p(2)`，按 `lo/hi` 对表；**禁用 `%.0f` 直出 uint64**。

---

## 11 取证过程坑（本批新增，供坑志收录）

1. **MATLAB 脚本名不能以 `_` 开头**：`-batch _ml_bitcheck` 报 `错误: 文本字符无效…`（`ml_bitcheck.err.txt` 首版留档即此错），改名为 `ml_bitcheck` 后 `EXIT=0`。TL 侧无此限制（`_tl_bit32.m` 正常）。
2. **`typecast` 第二参单引号在 TL 被拒**（`newtype must be a string scalar`），双引号可用。
3. **`fprintf('%.0f', uint64)` 在 MATLAB 丢精度**（见 §5）。
4. **TL 每次运行 stderr 必有 `[VM nn.n ms]`**，不可据此判失败；判据看 `EXIT` 与 `.out` 结束标记。
5. **MATLAB `.out` 是 CRLF、TL `.out` 是 LF**，逐字比对前须统一。

---

## 12 状态三件套

- **结果**：第 1 批真值补齐，20 个数据点中 **3 点完全一致（Z5/Z6/S4）、1 点值同类型异（Z2）、16 点不符**；`typecast` 位级能力成立（双引号 string + uint32 双字形态）。
- **覆盖了**：`im==0` 双精度复数的 ±0 / ±1e-16 / |re|>1 / re=±Inf 四类（12 格 + 6 个位级格）、f32 复数 4 格（含已对的 S4 护栏格）、1×2 多元素复数张量 2 案例（asin/atanh）、TL 实数路径 6 格对照、`typecast` 5 种类型名正负控、`%.0f`-uint64 精度陷阱负控。
- **没覆盖**：K4（大有限非轴向）、F5 推导依据、`num_complex` 逐行归因、`atanh(2)` 实数路径虚部符号、f32 张量、GPU 张量路径、`isreal` 折叠规则的通用性（只证 20 点，不是全函数规则）。

**本件不构成实现方案，也不改任何 `.rs`；`TL-L2-CPLX-INV-INF` 保持 `in_progress`，等 Leader 裁定是否以本批真值为验收基线。**

---

# 第 2 批：K4（大有限非轴向）/ F5（双 Inf）/ R7（`atanh(2)` 实参）

> 采集时刻 2026-12-11 10:44:xx–10:45:xx；两侧同一锚（TL `180,838,400 B / DC623D4C… / 09:38:05.003`；ML R2026a）。10 个格。
> 探针：`inv_probe_k4_f5.m`（ML）/ `inv_probe_k4_f5_tl.m`（TL），输出 `ml_inv_probe_k4_f5.out.txt` / `tl_inv_probe_k4_f5.out.txt`（`.err` 各一件；ML 侧 0 B、TL 侧仅 `[VM … ms]`）。两侧 `EXIT=0`。

## 13 逐格真值与现值

| tag | 表达式 | R2026a 真值（原文） | TL 现值 @r13 锚（原文） | 判定 |
|---|---|---|---|---|
| K4a | `asin(complex(1e16,1e16))` | `re=0.78539816339744828 im=37.881082258744648 isreal=0` | `re=NaN im=Inf` | **不符** |
| K4b | `asin(complex(1e8,1e8))` | `re=0.78539816339744828 im=19.460401514792284` | `re=-0.78539816339744828 im=17.675253104278607` | **不符（`re` 符号反 + `im` 量级错）** |
| K4c | `asin(complex(1e16,-1e16))` | `re=0.78539816339744828 im=-37.881082258744648` | 同左 | **符** |
| K4d | `atanh(complex(1e16,1e16))` | `re=4.9999999999999993e-17 im=1.5707963267948966` | `re=0 im=1.5707963267948966` | **不符（`re` 被归零）** |
| K4e | `atanh(complex(1e8,1e8))` | `re=5.0000000000000001e-09 im=1.5707963217948966` | `re=5.000000413701855e-09 im=1.5707963217948966` | **不符（`im` 逐位同，`re` 相对差 ≈8.27e-8）** |
| F5a | `asin(complex(Inf,Inf))` | `re=0.78539816339744828 im=Inf` | `re=NaN im=NaN` | **不符** |
| F5b | `asin(complex(Inf,-Inf))` | `re=0.78539816339744828 im=-Inf` | `re=NaN im=NaN` | **不符** |
| F5c | `atanh(complex(Inf,Inf))` | `re=0 im=1.5707963267948966`（`invre=Inf`） | `re=NaN im=NaN` | **不符** |
| F5d | `atanh(complex(Inf,-Inf))` | `re=0 im=-1.5707963267948966` | `re=NaN im=NaN` | **不符** |
| R7 | `atanh(2)`（**实参**） | `re=0.54930614433405489 im=1.5707963267948966 isreal=0` | 同左 | **符** |

**本批计数：符 2（K4c、R7）/ 不符 8。** 两批累计 **30 个数据点：完全一致 5、值同类型异 1、不符 24。**

## 14 R7 与 Z10 并置：把「符号错」钉在复数路径上

同一锚、同一函数、只差输入类型：

| 输入形态 | R2026a | TL 现值 | 结论 |
|---|---|---|---|
| `atanh(complex(2,0))`（Z10，第 1 批） | `(0.54930614433405489, **+**1.5707963267948966)` | `(同 re, **-**1.5707963267948966)` | 复数路径**符号反** |
| `atanh(2)`（R7，实参） | `(0.54930614433405489, +1.5707963267948966)` | `(0.54930614433405489, +1.5707963267948966)` | 实数路径**正确** |

⇒ 缺陷位置判定（本批实测、非推断）：**`atanh` 的虚部符号错只发生在复数直调路径（`atanh.rs:392` / `:340` / `:344`），实数路径（`atanh.rs:361-369` 的显式特判）是对的**。
`asin` 侧同理：`asin(complex(Inf,0))` → TL `(NaN,NaN)`，而 `asin(Inf)`（第 1 批 R5）→ `(1.5707963267948966, -Inf)`。

## 15 F5 的推导依据（本批补齐，含数值校验）

用 `asin(z) = -i·ln(i·z + sqrt(1-z²))`，取 `z = R(1+i)`、`R → ∞`：

1. `z² = 2R²i` ⇒ `1 - z² = 1 - 2R²i`，`|1-z²| ≈ 2R²`，`arg ≈ -π/2 + 1/(2R²)`；
2. 主值开方：`sqrt(1-z²) ≈ R√2·e^{-iπ/4}·e^{i/(4R²)} = R(1-i) + (1+i)/(4R) + O(R^-3)`；
3. `i·z = -R + iR = -R(1-i)`；
4. **两项主项精确相消**：`i·z + sqrt(1-z²) ≈ (1+i)/(4R)`，模 `√2/(4R) → 0`、辐角恒为 `π/4`；
5. `-i·ln(S) = arg(S) - i·ln|S|` ⇒ `re = π/4 = 0.785398163397448`、`im = ln(4R/√2) → +∞`。

**数值校验（逐位对上 R2026a）**：
- `R = 1e16`：`ln(4e16/√2) = 37.881082258744648` = K4a 真值 ✔
- `R = 1e8`：`ln(4e8/√2) = 19.460401514792284` = K4b 真值 ✔
- 取极限 `R = Inf` 即 `im = +Inf`，`re` 仍 `π/4` = F5a 真值 ✔；共轭输入 `z = R(1-i)` 给 `π/4 - i·ln(4R/√2)` = K4c / F5b ✔

`atanh(z) = ½[ln(1+z) - ln(1-z)]`，`z = R(1+i)`：`1+z ≈ R(1+i)`（`arg = π/4`）、`1-z ≈ -R(1+i)`（`arg = 5π/4`）⇒ 差 `/2` 得 `im = +π/2` = F5c ✔；`z = R(1-i)` 时 `arg(1+z) = -π/4`、`arg(1-z) = 3π/4` ⇒ `im = -π/2` = F5d ✔；同一展开的实部给 `re ≈ 1/(2R)`（`R=1e16` 得 `5e-17` = K4d 真值 ✔、`R=1e8` 得 `5e-9` = K4e 真值 ✔）。

⇒ **F5 不再是「只有真值、没有推导」**：`Im = ±Inf` 不是溢出，而是「主项相消后模长趋 0，`ln` 变 `-∞`」，`Re` 由残差的辐角 `π/4` 决定，`atanh` 侧则是 `±π/2` 的分支切割极限。

## 16 本批对实现预判的四条修正（须 Leader 知悉）

1. **「只按输入含 `±Inf` 才特判」不够**：K4a（`1e16`）、K4b（`1e8`）都是**有限输入**却已崩，K4b 甚至给出有限错值（`re` 符号反），**不会报 NaN 提醒**。分流触发条件必须按 `|z|` 量级/相消严重度判定，不能按 `isinf` 判定。
2. **`zero_small` 在 K4d 上有实证危害**：真值 `re = 5e-17`，TL 归零成 `0`（`5e-17 < 1e-12`）；`atanh(1e16+1e16i)` 这类「大虚部 + 微小实部」是常态而非边角。
3. **K4e 属「公式精度」面，前置分流救不了**：真值 `re` 恰为 `1/(2R)=5e-9`，TL 相对误差 8.27e-8（`im` 已逐位相同）。要修只能改公式排布（对抗性相消），**超出本单「输入分类 + 前置分流」范围**，需另裁——本批只登记，不掩。
4. **`asin` 的相消不对称**：`1e16+1e16i` 崩、`1e16-1e16i` 反而对（K4a vs K4c）。修法必须两个象限都验，不能只测一个符号。

## 17 第 2 批状态三件套

- **结果**：10 格中符 2（K4c、R7）、不符 8；F5 推导依据补齐并经三个数值点逐位校验；「符号错只在复数路径」由 Z10/R7 并置实测钉死。
- **覆盖了**：`asin` 大有限非轴向（`1e16`/`1e8`，±虚部）、`atanh` 同两类、双 `Inf` 四格（`±Inf` 虚部），`atanh` 实参对照格。
- **没覆盖**：`|z|` 的崩溃边界扫描（本批只取 `1e8`、`1e16` 两点，未二分定位阈值）；`atanh` 大有限非轴向的精度面（只 2 点）；f32 与张量的 K4/F5；`num_complex` 内部逐行归因仍未做。

---

# 第 3 批：`|z|` 量级扫描 + `num_complex` 逐行归因

> 采集时刻 2026-12-11 10:53:xx–10:54:xx；同一锚。12 格（`asin` 6 + `atanh` 6，`z = R(1+i)`，`R = 1e6, 1e7, 1e8, 1e9, 1e10, 1e12`）。
> 探针 `inv_probe_scan.m` / `inv_probe_scan_tl.m`；输出 `ml_inv_probe_scan.out.txt` / `tl_inv_probe_scan.out.txt`；两侧 `EXIT=0`。

## 18 扫描结果（12 格全部不符）

| tag | R2026a 真值（原文） | TL 现值 @r13 锚（原文） | 偏差性质 |
|---|---|---|---|
| A_R1e+06 | `re=0.78539816339732327 im=14.855231328804193` | `re=0.78563099226402111 im=14.855223687235171` | `re` 绝对差 **2.3e-4** |
| A_R1e+07 | `re=0.78539816339744706 im=17.157816421798238` | `re=0.78539816339744828 im=17.189745288496905` | `im` 差 **0.032** |
| A_R1e+08 | `re=0.78539816339744828 im=19.460401514792284` | `re=-0.78539816339744828 im=17.675253104278607` | `re` **符号反** + `im` 量级错 |
| A_R1e+09 | `re=0.78539816339744828 im=21.762986607786328` | `re=NaN im=Inf` | 全崩 |
| A_R1e+10 | `re=0.78539816339744828 im=24.065571700780374` | `re=-0.78539816339744828 im=12.823222840358989` | `re` 符号反 + `im` 差 11.24 |
| A_R1e+12 | `re=0.78539816339744828 im=28.670741886768464` | `re=NaN im=Inf` | 全崩 |
| T_R1e+06 | `re=4.9999999999991665e-07 im=1.5707958267948967` | `re=4.9999999962579977e-07 im=1.5707958267948965` | `re` 相对差 7.5e-10 |
| T_R1e+07 | `re=4.9999999999999912e-08 im=1.5707962767948966` | `re=4.9999998807948032e-08 im=1.5707962767948966` | `re` 相对差 2.4e-8 |
| T_R1e+08 | `re=5.0000000000000001e-09 im=1.5707963217948966` | `re=5.000000413701855e-09 im=1.5707963217948966` | `re` 相对差 8.3e-8 |
| T_R1e+09 | `re=5.0000000000000003e-10 im=1.5707963262948965` | `re=5.000000413701855e-10 im=1.5707963262948965` | `re` 相对差 8.3e-8 |
| T_R1e+10 | `re=5.0000000000000002e-11 im=1.5707963267448966` | `re=4.999911595859885e-11 im=1.5707963267448966` | `re` 相对差 **1.8e-5** |
| T_R1e+12 | `re=4.9999999999999999e-13 im=1.5707963267943965` | `re=0 im=1.5707963267943965` | `re` 被 **zero_small 归零** |

**闭式校验**（`im = ln(4R/√2)`、`atanh re = 1/(2R)`）：六档 `im` 预测 `14.8552313288042 / 17.1578164217982 / 19.4604015147923 / 21.7629866077863 / 24.0655717007804 / 28.6707418867685` 与 R2026a **六档全中**；`atanh re` 预测 `5e-7/5e-8/5e-9/5e-10/5e-11/5e-13` 六档全中 ⇒ 第 2 批 §15 的渐近式在 `1e6 ≤ R ≤ 1e12` 全区间成立，不是只在极限点碰巧。

## 19 归因（已证，源码 + 代数代入 + 实测吻合；不再标「推定」）

依赖源码：`C:\Users\admin\.cargo\registry\src\rsproxy.cn-e3de039b2554c837\num-complex-0.4.6\src\lib.rs`，**94,503 B / LF 2951 / CR 0 / sha256 `FA858DA4B11CA29723F55579A52918E1851C725E05E8C031321456A5E86697A6`**（cargo registry 全部 mtime 归一为 `2006-07-24 09:21:28.000` ⇒ **按 sha 引用，不看 mtime**）。

| 位置 | 原文 | 引用格式 |
|---|---|---|
| `lib.rs:450-454` | `pub fn asin(self) -> Self { … -i * ((Self::one() - self * self).sqrt() + i * self).ln() }` | `<450>|pub fn asin` … `<453>|    -i * ((Self::one() - self * self).sqrt() + i * self).ln()` |
| `lib.rs:560-570` | `pub fn atanh(self) -> Self { … if self == one {…} else if self == -one {…} ((one + self).ln() - (one - self).ln()) / two }` | `<569>|        ((one + self).ln() - (one - self).ln()) / two` |

1. **F5（双 `Inf`）NaN 归因 —— 已证**：`asin` 第一步 `self * self`，对 `(Inf, Inf)` 得实部 `Inf·Inf − Inf·Inf = Inf − Inf = NaN` ⇒ `z² = (NaN, Inf)` ⇒ `1 - z² = (NaN, -Inf)` ⇒ `.sqrt()`、`.ln()` 一路 NaN，再乘 `-i` 仍是 NaN。**乘法侧本身就在这里把信息毁掉，反函数无法事后恢复**（与 `LOCALIZE-INV-INF.md` C2「只能前置分流」一致，但本条给出的是逐行证据，不是推断）。
2. **Z10（`atanh(complex(2,0))` 虚部符号反）归因 —— 已证**：`z = 2` ⇒ `(one - self) = -1`，`(-1.0).ln()` 在该实现里取 `+iπ`（负实轴主值）⇒ `0 − iπ` 除以 2 得 `−iπ/2` ⇒ `im = -1.5707963267948966`。R2026a 对分支切割 `[1, ∞)` 取「**从下方连续**」（其 docstring 亦写 `[1, ∞), continuous from below`），故 `1-z` 走 `−iπ` 一侧 ⇒ `im = +π/2`。**差异是分支切割取侧，不是精度**；靠加速/换算法无法自动消除，必须显式判定符号。
3. **`asin` 大 `|z|` 崩坏的定量归因 —— 已证**：`sqrt(1-z²) + i·z` 两个 `O(R)` 量相消到 `O(1/R)`，相消因子约 `R²` ⇒ `R = 1e6` 已损失约 12 位十进制有效数字。实测 `A_R1e+06` 的 `re` 绝对误差 `2.3e-4`、`im` 误差 `8e-6`，与该预测一致；随 `R` 增大相消加剧，到 `1e9/1e12` 直接退化为 `NaN/Inf`，在 `1e8/1e10` 给出符号反转的有限错值。**⇒ 触发条件不能按 `isinf` 判，`1e6` 就必须接管。**
4. **`atanh` 大 `|z|` 的 `re` 精度退化归因 —— 已证**：`(1+z).ln() − (1-z).ln()` 是「两个量级相近的大数相减得到小数」，条件数约 `2R·ln(R√2)`：`R=1e6` ⇒ `2.9e7`，乘 1 ulp（`1e-16`）得 `2.9e-9`（实测 `7.5e-10`，同量级）；`R=1e10` ⇒ `4.6e11×1e-16 = 4.6e-5`（实测 `1.8e-5`，同量级）。**⇒ 这是公式条件数问题，前置分流到实数路径也无法救**（`K4` 是真复数，没有实数路径可去）。

## 20 zero_small 的归零边界（实测）

真值 `atanh(R(1+i)).re = 1/(2R)`；`zero_small` 阈值 `1e-12` ⇒ 理论边界 `R ≈ 5e11`。实测：`R=1e10` 得 `4.999911595859885e-11`（**未归零**）、`R=1e12` 得 `0`（**归零**）⇒ 边界落在 `5e11 < R < 1e12`，与理论一致。**⇒「大虚部 + 微小实部」在 `R ≥ 5e11` 时会被 `zero_small` 抹成精确 `0`**，这是 `zero_small` 禁改条款下必须显式登记的已知损失面。

## 21 第 3 批状态三件套

- **结果**：12 格全部不符；归因从「推定」升级为「已证」（`num-complex 0.4.6 lib.rs:450-454` / `:560-570` 逐行 + 代数代入 + 闭式六档全中 + 条件数量级吻合）。
- **覆盖了**：`asin`/`atanh` 在 `R = 1e6…1e12` 的六档量级、`atanh re` 的 `zero_small` 归零边界、五类成因（`Inf−Inf` 相消 / 分支切割取侧 / `O(R)` 相消 / 两个 `ln` 相减 / `zero_small`）。
- **没覆盖**：`R` 在 `1e5–1e6` 与 `5e11–1e12` 的精确阈值二分；f32 与张量的同扫描；`atanh` 在 `|im|≫|re|`（非 `45°` 方向）的系统扫描；GPU 路径未实跑。

---

# 第 4 批：f32（single）与多元素张量上的 K4 / F5

> 采集时刻 2026-12-11 11:06:xx–11:07:xx；同一锚。17 个数据点（single 9 格 + 张量 4 案例 8 元素）。
> 探针 `inv_probe_f32_k4f5.m` / `inv_probe_f32_k4f5_tl.m`；输出 `ml_inv_probe_f32_k4f5.out.txt` / `tl_inv_probe_f32_k4f5.out.txt`；两侧 `EXIT=0`。

## 22 f32（single）9 格：全部不符

| tag | R2026a 真值（原文） | TL 现值 @r13 锚（原文） | 判定 |
|---|---|---|---|
| SF5a | `asin(single Inf + single Inf i)` → `xcls=single ycls=single re=0.78539818525314331 im=Inf` | `re=NaN im=NaN` | 不符 |
| SF5b | `atanh` 同输入 → `re=0 im=1.5707963705062866` | `re=NaN im=NaN` | 不符 |
| SF5c | `asin(single Inf - single Inf i)` → `re=0.78539818525314331 im=-Inf` | `re=NaN im=NaN` | 不符 |
| SF5d | `atanh` 同输入 → `re=0 im=-1.5707963705062866` | `re=NaN im=NaN` | 不符 |
| SK4a | `asin(single 1e3 + single 1e3 i)` → `re=0.78539806604385376 im=7.9474759101867676` | `re=0.67474097013473511 im=7.8472743034362793` | 不符（`re` 差 0.111、`im` 差 0.100） |
| SK4b | `asin(single 1e4 + …)` → `re=0.78539818525314331 im=10.25006103515625` | `re=NaN im=Inf` | 不符（全崩） |
| SK4c | `asin(single 1e6 + …)` → `re=0.78539818525314331 im=14.855232238769531` | `re=2.3561944961547852 im=2.4260151386260986` | 不符（完全失真） |
| SK4d | `atanh(single 1e3 + …)` → `re=0.00049999990733340383 im=1.5702962875366211` | `re=0.00049996376037597656 im=1.5702962875366211` | 不符（`im` 同、`re` 相对差 7.2e-5） |
| SK4e | `atanh(single 1e6 + …)` → `re=4.9999999873762135e-07 im=1.5707957744598389` | `re=4.76837158203125e-07 im=1.5707957744598389` | 不符（`re` 相对差 **4.6%**） |

**f32 阈值结论（新）**：f32 的 `eps = 1.19e-7`，`asin` 的 `O(R)` 相消在 **`R ≈ 1e3` 就已可见（`re` 差 0.111）、`1e4` 直接 `NaN/Inf`**。⇒ **f32 的接管阈值必须单独定，不能沿用 f64 的 `1e6`**；同一个分流阈值套两个精度会一边漏、一边过度接管。

## 23 张量 4 案例 8 元素：全部不符，且逐元素与标量同值

| tag | R2026a 真值（原文） | TL 现值 @r13 锚（原文） | 判定 |
|---|---|---|---|
| TT1 `asin([(1e16,1e16) (1e8,1e8)])` | `numel=2 cls=double`；`e1 re=0.78539816339744828 im=37.881082258744648`；`e2 re=0.78539816339744828 im=19.460401514792284` | `e1 re=NaN im=Inf`；`e2 re=-0.78539816339744828 im=17.675253104278607` | 2/2 不符 |
| TT2 `atanh([同左])` | `e1 re=4.9999999999999993e-17 im=1.5707963267948966`；`e2 re=5.0000000000000001e-09 im=1.5707963217948966` | `e1 re=0 im=1.5707963267948966`；`e2 re=5.000000413701855e-09 im=1.5707963217948966` | 2/2 不符 |
| TT3 `asin([(Inf,Inf) (Inf,-Inf)])` | `e1 (0.78539816339744828, Inf)`；`e2 (0.78539816339744828, -Inf)` | `e1 (NaN,NaN)`；`e2 (NaN,NaN)` | 2/2 不符 |
| TT4 `atanh([同左])` | `e1 (0, 1.5707963267948966)`；`e2 (0, -1.5707963267948966)` | `e1 (NaN,NaN)`；`e2 (NaN,NaN)` | 2/2 不符 |

**张量结论**：TT1_e2 与标量 `K4b` 现值**逐位相同**（`-0.78539816339744828, 17.675253104278607`）、TT2_e1 与标量 `K4d` 现值**逐位相同**（`0, 1.5707963267948966`）⇒ **张量路径与标量路径同病、无独立缺陷**；修标量即覆盖张量（前提是两处闭包都被同一分类逻辑接管）。`numel`/`class` 两侧一致。

## 24 累计计数（四批）

| 批 | 数据点 | 完全一致 | 值同·类型异 | 不符 |
|---|---|---|---|---|
| 1（K1 + f32 基础 + 张量 Inf） | 20 | 3（Z5/Z6/S4） | 1（Z2） | 16 |
| 2（K4/F5/R7） | 10 | 2（K4c/R7） | 0 | 8 |
| 3（`|z|` 量级扫描） | 12 | 0 | 0 | 12 |
| 4（f32 + 张量的 K4/F5） | 17 | 0 | 0 | 17 |
| **合计** | **59** | **5** | **1** | **53** |

## 25 第 4 批状态三件套

- **结果**：17 点全不符；f32 接管阈值须独立（`1e3` 起可见、`1e4` 崩）；张量路径与标量路径逐位同值、无独立缺陷。
- **覆盖了**：single 的 F5 四格（`±Inf` 虚部）与 K4 五格（`1e3/1e4/1e6`）、double 张量的 K4 两案例与 F5 两案例（各 2 元素）、`class` 维度。
- **没覆盖**：f32 张量（single 张量）；f32 的 `zero_small_f32` 归零边界（阈值同为 `1e-12`，但 f32 `re=1/(2R)` 在 `R` 更小处就触底）；GPU 张量路径；`|im|≫|re|` 方向。

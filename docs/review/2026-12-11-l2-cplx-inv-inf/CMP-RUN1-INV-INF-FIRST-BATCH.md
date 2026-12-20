# CMP-RUN1 — 第一批实跑：与 `Inf*1i` 构造直接相关的 10 格（`CMP-A1…A5` / `CMP-B1…B5`）

**件性质**：实跑段，按 Leader 2026-12-19 22:06:48 放行。只跑、只报告；**未改任何源码、未改任何断言、未改纸面清单**（`PAPER-ASIN-ATANH-LOCI-AND-CMP-GRID.md` 仍 15,433 B / `6f0b129600a559cc059fd2fbdef1d388be44f382bd670b0e29c3f3a3569d5909`）。
**未跑**：`cargo`/`rustc`/`link`/`cl` 任何形式；**未取** `target\` 任何指纹；**未用** `target\debug\tensorlab.exe`（M2 产物）。
**时间基准**：`TZ=China Standard Time (+08:00)`；实跑时段 2026-12-19 22:08–22:11。

---

## §0 锚（两侧）

| 项 | 值 |
|---|---|
| TL exe | `F:\软件开发\TensorLab\docs\review\2026-12-11-l5-field-assign-autocreate\exe-frozen\tensorlab-380bf0df.exe`；**180,862,464 B**；sha256 `380bf0df2ab70f442a2b4ab8afab5d0617bf3fc53883e0e71d8813488705d07f`（**本次自算**，与 Leader 所报逐位相等）；mtime 2026-12-13 18:10:52.250 |
| **配对标** | 该 exe 是 r14e（M0/基线源码构建），与**现源码**（含 12-19 之前的 M0 恢复态）配对——**推断·未证**（Leader 22:06 口径，此处照录不改） |
| MATLAB | `D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe`；`MATLABVER=26.1.0.3203278 (R2026a)`（TL 侧同脚本打印 `MATLABVER=0.6.2`） |
| 进程态（跑前核） | `Get-Process cargo,rustc,MATLAB` 无输出（跑前无窗）；MATLAB 与 TL 串行，不并发 |

---

## §1 命令行原文与退出码

```
MATLAB 侧（两次）：
  "D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" -sd "C:\tmp_mlprobe" -batch inv_inf_cmp
  "D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" -sd "C:\tmp_mlprobe" -batch inv_inf_cmp_c
  → EXIT=0 / EXIT=0；err 各 0 B
TL 侧（两次）：
  "F:\软件开发\TensorLab\docs\review\2026-12-11-l5-field-assign-autocreate\exe-frozen\tensorlab-380bf0df.exe" run "F:\软件开发\TensorLab\docs\review\2026-12-11-l2-cplx-inv-inf\truth\inv_inf_cmp_tl.m"
  "…\tensorlab-380bf0df.exe" run "…\truth\inv_inf_cmp_c_tl.m"
  → EXIT=0 / EXIT=0；stderr 各 15 B = `[VM … ms]`（既有口径：stderr 非空属正常，有 `PROBE_END` 即成功）
```

**读法与环境两处如实说明**：
- MATLAB `-sd` 必须纯 ASCII：本机 `$env:TEMP` = `f:\软件开发\UAVWAL~1\TMP_US~1` **含 CJK**，按坑 89 改指向纯 ASCII 的 `C:\tmp_mlprobe`（脚本名不以 `_` 开头，`StandardOutputEncoding=UTF8`）。
- 换行风格：MATLAB `.out` 是 CRLF（LF 34 / CR 34），TL `.out` 纯 LF（CR 0）；逐字比较前须去 CR。

---

## §2 表 A —— 原表达式 10 格（`Inf*1i` 构造写法，按清单原文）

**要点：10/10 格的输入在 TL 侧就与已确立构造规则不等**——TL 的 `Inf*1i` 给出 `inre=NaN`（规则要求 `re` 精确 `+0`）。因此按原表达式，这 10 格**测的不是 `asin`/`atanh`**。

| 格 | 表达式 | 输入（已确立规则 · §3.3 of 纸面件） | TL 实测输入 | TL 实测输出 | MATLAB 实测（本次） | 判定 |
|---|---|---|---|---|---|---|
| CMP-A1 | `asin(Inf*1i)` | `(0,+Inf)` | `inre=NaN inim=Inf` | `re=NaN im=NaN`（bits `re 0/0xFFF80000 im 0/0xFFF80000`） | `re=0 im=Inf invre=Inf isreal=0 class=double`；bits `re 0/0 im 0/0x7FF00000` | **不符（输入已断）** |
| CMP-A2 | `asin(-Inf*1i)` | `(0,-Inf)` | `inre=NaN inim=-Inf` | `re=NaN im=NaN` | `re=0 im=-Inf invre=Inf`；bits `im 0/0xFFF00000` | **不符（输入已断）** |
| CMP-A3 | `asin(Inf+Inf*1i)` | `(+Inf,+Inf)` | `inre=NaN inim=Inf` | `re=NaN im=NaN` | `re=0.78539816339744828 im=Inf invre=1.2732395447351628` | **不符（输入已断）** |
| CMP-A4 | `asin((Inf*1i)*1i)` | `(-Inf,0)` | `inre=NaN inim=NaN` | `re=NaN im=NaN` | 输入 `-Inf,0 isreal=1`；输出 `re=-1.5707963267948966 im=Inf`（≡ 已确立 `asin(-Inf)`） | **不符（输入已断）** |
| CMP-A5 | `asin(NaN*1i)` | `(0,NaN)` | `inre=NaN inim=NaN` | `re=NaN im=NaN` | `re=NaN im=NaN`（`isreal=0 class=double`） | 输出值同 / **输入不符**（`re` 应 `+0`） |
| CMP-B1 | `atanh(Inf*1i)` | `(0,+Inf)` | `inre=NaN inim=Inf` | `re=NaN im=NaN` | `re=0 im=1.5707963267948966 invre=Inf` | **不符（输入已断）** |
| CMP-B2 | `atanh(-Inf*1i)` | `(0,-Inf)` | `inre=NaN inim=-Inf` | `re=NaN im=NaN` | `re=0 im=-1.5707963267948966 invre=Inf` | **不符（输入已断）** |
| CMP-B3 | `atanh(Inf+Inf*1i)` | `(+Inf,+Inf)` | `inre=NaN inim=Inf` | `re=NaN im=NaN` | `re=0 im=1.5707963267948966 invre=Inf` | **不符（输入已断）** |
| CMP-B4 | `atanh((Inf*1i)*1i)` | `(-Inf,0)` | `inre=NaN inim=NaN` | `re=NaN im=NaN` | 输入 `-Inf,0 isreal=1`；输出 `re=-0 (hi=0x80000000) im=-1.5707963267948966 invre=-Inf`（≡ 已确立 `atanh(-Inf)`） | **不符（输入已断）** |
| CMP-B5 | `atanh(NaN*1i)` | `(0,NaN)` | `inre=NaN inim=NaN` | `re=NaN im=NaN` | `re=NaN im=NaN` | 输出值同 / **输入不符** |

**表 A 判定**：输入侧 **10/10 不符**（TL 的 `Inf*1i` → `re=NaN`）；因此表达式级 10 格**全部阻塞在构造**。

---

## §3 表 B —— 绕过硬构造的补充格（`complex(re,im)` 直构，标 `c`；10 格）

**为何加这一组**：Leader 要的是「能最快证伪 `num_complex` 兜底」的格；表 A 已证明按 `Inf*1i` 写法测不到 `asin`/`atanh`，故以 `complex(re,im)` 直构同 5 个分量形态（`CMP-A1c…A5c` / `CMP-B1c…B5c`），TL 侧输入**逐位正确**（`inre=0 invre=Inf`），从而把 `asin`/`atanh` 的复数路径单独暴露出来。

| 格 | 表达式 | 预期（已确立来源） | TL 实测（r14e 冻结 exe） | MATLAB 实测（本次） | 判定 |
|---|---|---|---|---|---|
| CMP-A1c | `asin(complex(0,Inf))` | 未预设输出；输入已确立 `(0,+Inf)` | 输入 `inre=0 ininvre=Inf`（正确）；输出 `re=NaN im=NaN` | `re=0 im=Inf invre=Inf isreal=0`；bits `re 0/0 im 0/0x7FF00000` | **不符** |
| CMP-A2c | `asin(complex(0,-Inf))` | 未预设输出 | 输入正确；输出 `NaN,NaN` | `re=0 im=-Inf invre=Inf` | **不符** |
| CMP-A3c | `asin(complex(Inf,Inf))` | 未预设输出 | 输入正确；输出 `NaN,NaN` | `re=0.78539816339744828 im=Inf` | **不符** |
| CMP-A4c | `asin(complex(-Inf,0))` | `asin(-Inf)` 已确立 `(-1.5707963267948966, +Inf)`（`asin.rs:330` 引 `truth/truth_probe2.out.txt` sha256 `207B93FA6A21FFCF57EB299E2A454C6645CB9FFCA65D995CA907223FCA0A8B9B`） | 输入正确；输出 `NaN,NaN` | `re=-1.5707963267948966 im=Inf`（与已确立一致） | **不符**（TL 违已确立真值） |
| CMP-A5c | `asin(complex(0,NaN))` | 未预设输出 | 输入正确；输出 `NaN,NaN`（hi=`0x7FF80000`） | `re=NaN im=NaN`（hi=`0xFFF80000`） | 值同（NaN）/ **NaN 位模式异** |
| CMP-B1c | `atanh(complex(0,Inf))` | 未预设输出 | 输入正确；输出 `NaN,NaN` | `re=0 im=1.5707963267948966 invre=Inf` | **不符** |
| CMP-B2c | `atanh(complex(0,-Inf))` | 未预设输出 | 输入正确；输出 `NaN,NaN` | `re=0 im=-1.5707963267948966 invre=Inf` | **不符** |
| CMP-B3c | `atanh(complex(Inf,Inf))` | 未预设输出 | 输入正确；输出 `NaN,NaN` | `re=0 im=1.5707963267948966 invre=Inf` | **不符** |
| CMP-B4c | `atanh(complex(-Inf,0))` | `atanh(-Inf)` 已确立 `(-0, -1.5707963267948966)`（`atanh.rs:361-363` 引 `truth/truth_probe2.out.txt`，sha256 `207B93FA6A21FFCF57EB299E2A454C6645CB9FFCA65D995CA907223FCA0A8B9B`） | 输入正确；输出 `NaN,NaN` | `re=-0 (hi=0x80000000) im=-1.5707963267948966 invre=-Inf`（与已确立一致） | **不符** |
| CMP-B5c | `atanh(complex(0,NaN))` | 未预设输出 | 输入正确；输出 `NaN,NaN`（hi=`0x7FF80000`） | `re=NaN im=NaN`（hi=`0xFFF80000`） | 值同（NaN）/ **NaN 位模式异** |

**表 B 判定**：输入 10/10 逐位同；**输出 8/10 不符（TL 一律 `NaN,NaN`，MATLAB 为 `0` / `±Inf` / `π/2` / `π/4` / `-0` 系列）、2/10 值同（`NaN*1i` 两格）但 NaN 位模式异**（MATLAB `0xFFF80000` 负静 NaN；TL `0x7FF80000` 正静 NaN）。

---

## §4 计数与当前态

| 项 | 数 |
|---|---|
| 本批跑的清单格 | 10（`CMP-A1…A5`、`CMP-B1…B5`） |
| 表 A：输入不符 | **10 / 10**（`Inf*1i` 构造：TL `re=NaN`） |
| 表 A：输出不符（值） | 8 / 10（A5/B5 值同） |
| 表 B（补充 c 格）：输入不符 | 0 / 10 |
| 表 B：输出不符（值） | **8 / 10** |
| 表 B：位级差异 | 10 / 10（含 2 格 NaN 位模式差异） |
| **未跑** | `CMP-A6…A10`、`CMP-B6…B10` 共 **10 格，仍「待跑·未验证」** |

**结论（只报告，不下修法结论）**：
1. 原表达式 10 格被**上游构造缺陷**挡住：TL 的 `Inf*1i` 给出 `(NaN, Inf)` 而非 `(0, +Inf)`——`0·Inf` 在「实标量 × 复数」逐分量乘里出了 `NaN`；这属于 `TL-L2-CPLX-SCALAR-SCALE-R2` 的 P7 同域问题，本单**不改、不并入、不判归属**。
2. 绕开构造后，**`num_complex` 兜底被证伪**：8/10 是硬失败（TL `NaN,NaN` vs MATLAB 有限/`±Inf`），不是位级微差；与纸面件 §2 的静态推理方向一致（`0·Inf` / `Inf-Inf` → NaN）。
3. `NaN*1i` 两格值同属**平凡同**（两边都 NaN），且 NaN 位模式不同，**不得**记成「通过」。

---

## §5 未做 / 合规

- 未跑 `cargo`/`rustc`/`link`/`cl`；未取 `target\` 任何指纹；未用 `target\debug\tensorlab.exe`。
- 未改任何源码（含 `resolve.rs`、`plotting.rs`、`shape.rs`）；未改任何断言/用例。
- MATLAB 用 `-batch` + UTF-8（`StandardOutputEncoding=UTF8`），`-sd` 指向纯 ASCII `C:\tmp_mlprobe`，脚本名不以 `_` 开头；TL 用 `run "<file>"`。两侧输出**分文件**落盘。
- 本次只新增探针与输出件、以及本报告；纸面件未改。

---

## §6 落盘三元组（探针 / 输出，逐件自算；口径：LF=0x0A 计数，CR=0x0D 计数，行数口径 B = LF+1）

| 文件（`truth\` 下） | bytes | LF | CR | sha256 |
|---|---|---|---|---|
| `inv_inf_cmp.m` | 4,826 | 66 | 0 | `bee6fa1060bee63cad0d9e409503a27117911aa0be3725d7d68a157de773fe1f` |
| `inv_inf_cmp_tl.m` | 4,826 | 66 | 0 | `bee6fa1060bee63cad0d9e409503a27117911aa0be3725d7d68a157de773fe1f` |
| `inv_inf_cmp_c.m` | 4,932 | 65 | 0 | `8455de9d464dafeb9f91025d62250bc244fc21b085bf6d9f04889dd9d983ae54` |
| `inv_inf_cmp_c_tl.m` | 4,932 | 65 | 0 | `8455de9d464dafeb9f91025d62250bc244fc21b085bf6d9f04889dd9d983ae54` |
| `ml_inv_inf_cmp.out.txt` | 2,232 | 34 | 34 | `54f847ea9d5530c763e238f66d21d55f07f97a18f72cb4084362654b4e55dbd9` |
| `ml_inv_inf_cmp.err.txt` | 0 | 0 | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `tl_inv_inf_cmp.out.txt` | 2,074 | 34 | 0 | `ad508325ae5a42f92e1416d0c9b27b9892751893302883cf3595c6d41d7bd2ac` |
| `tl_inv_inf_cmp.err.txt` | 15 | 1 | 0 | `47484b541a894a30f7fceaa675ebf3380619c0857e0db84abbcbdf1cacc3d272` |
| `ml_inv_inf_cmp_c.out.txt` | 2,307 | 33 | 33 | `5b2efa42e575deefc78fef8fe42ec45abb837a05c84b08fc379681152953b687` |
| `ml_inv_inf_cmp_c.err.txt` | 0 | 0 | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `tl_inv_inf_cmp_c.out.txt` | 2,130 | 33 | 0 | `ce8228b263a98301de5de2d42851c59b22024713e7b90d2ce9018c6c147b3cf7` |
| `tl_inv_inf_cmp_c.err.txt` | 15 | 1 | 0 | `442db66f75abf754b568b4b251adb7a200ae7c9b44515f34f7c6fbc721deb682` |

- TL exe 锚自算：180,862,464 B / `380bf0df2ab70f442a2b4ab8afab5d0617bf3fc53883e0e71d8813488705d07f`（与 Leader 所报逐位相等）。
- 本报告自身的 bytes / LF / CR / sha256：见交付消息（写入后实测，本件不自报未测值）。

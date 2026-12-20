# 结单报告：TL-L2-ELFUN-INV-INF-BRANCH（L2 反三角/相位 ±Inf 与虚轴越分支对齐 R2026a）

负责人：numeric-core-lead　结单时间：2026-12-11 02:0x
被测物：`exe-frozen\tensorlab-E223E4F4.exe`（180,822,528 B / `E223E4F4154B69D2ABDE47D37308CA701D70166A78ACFAD5222F0C20B67E2396`，代号 **E223E4F4**）
改前基线 exe：r8 `88602334…311BDF`（180,770,304 B）
详细逐格表与证据清单见同目录 `AFTER-R10.md`（**19,998 B / LF 204 / CR 0 / `84A67ACA965A282110884213AC48C091DB11E7220DD77A000CD5867FA7BA9FC2`**，本文只给结论与索引，不重复贴 55 行表）与 `FINDINGS-baseline.md`（改前取证，17,012 B / `2FB0F1B0…71F0A0C`）。

---

## 交付物

### 1. 内核改动 4 件（均为 L2 `runmat-runtime` builtin，未动共享件 `map_complex_tensor` / `map_real_tensor_promoting`）

| 文件 | 关键位置 | 改动要点 |
|---|---|---|
| `trigonometry\asin.rs` | `asin_real_parts` :345–352、`asin_real_parts_f32` :354–360 | `is_nan` 直接取实（虚部 0，输出类 real）；`|x|>1` 用 `(sign(x)·π/2, -sign(x)·acosh(|x|))`，`acosh(Inf)=Inf` 自动覆盖 `±Inf`（**不设特例**）；域内去掉 `zero_small`（`ZERO_EPS` 不再抹小值） |
| `trigonometry\atan.rs` | `atan_complex_components` :360–371、`_f32` :373–382 | `re==0 && im.is_finite() && im.abs()>1` 时用 `(-sign(im)·π/2, sign(im)·atanh(1/|im|))`；`|Im|==1` 仍走 `num_complex`；f32 侧新增同名组件函数并包闭包调用（`map_complex_tensor` 的 F32 位是 `Fn((f32,f32))->(f32,f32)` 单元组签名） |
| `trigonometry\atanh.rs` | `atanh_real_parts` :351–370、`_f32` :372–389、`atanh_real_outside_domain` :424–432 | 域内去 `zero_small`；非有限按 `is_sign_negative()` 返 `(±0, ±π/2)`；越界域 `im = FRAC_PI_2.copysign(x)`（**旧注释"恒 +π/2"已按真值改写**） |
| `elementwise\angle.rs` | `angle_scalar` :272–281、`angle_scalar_f32` :283–285 | `re==0.0 && im==0.0 ⇒ +0.0`，不再裸调 IEEE `im.atan2(re)`；f32 版只判 `re==0.0` 且**前提写死**（唯一调用点 `angle_tensor` 的 F32 分支只服务实输入，将来加 f32 复数路径须改成 `re==0 && im==0`） |

配套（非内核）：`.tmp\stage\patch-inv\{PATCH-INV-R9.review.diff, apply-inv-r9.ps1, backup\*.before-r9}`（补丁原文 + 可复现装树脚本 + 改前备份）；`scripts\run_after_r10.ps1`（改后对拍脚本，内置被测物 sha 校验）。

### 2. 判据口径（写死，供后续复用）
- **位级判据、零 epsilon**：所有 PASS/FAIL 均按 `%.17g` 打印后逐字比对，不使用容差判「对齐」。
- **容差只用于"既有 ulp 差"单列**：`A3/A6/M16/M17/F3` 属改前既有 ulp 级差，**不算修复也不算回归**。
- **控制组**：凡「某符号/开关是否真到达被测代码」必须同一次运行内置正控（`1/(-0)=-Inf`、`1/(0)=Inf`、`atan2(0,-0)=0`），否则「真值不同」与「探针没传」无法分开。

---

## 证据

### 1. R2026a 真值原件（仓内可回取，`%TEMP%` 不作证据载体）

| 文件 | bytes | LF | CR | sha256 |
|---|---|---|---|---|
| `truth\truth_probe2.out.txt`（C1–C5 控制组 + M1–M23） | 1,263 | 28 | 28 | `207B93FA6A21FFCF57EB299E2A454C6645CB9FFCA65D995CA907223FCA0A8B9B` |
| `truth\truth_probe3.out.txt`（N1–N8，含 `isreal`） | 334 | 8 | 8 | `BCA4C8E0B3A188701D3F996B57721BD76B872D6B9347CF425D18AC4B6ECC39D6` |
| `docs\review\2026-12-10-l2-sind-cosd-degree\raw-inv-ml.stdout.bin`（21 格 ML 原件） | 993 | 21 | 21 | `24AC0AFA848AA66E4E7BA89466402D0159C9CB588BEA556A0637E7A63E7AB187` |
| 两侧 `.err.txt` | 0 | 0 | 0 | `E3B0C442…5B7852B855`（空串 sha） |

**真值缺项（不补不猜）**：`atan(-1i)`、`atan(-Inf)`、`atanh(0.5)`、`angle(1e-320)`、`asind(-1e-16)`、`asecd(1e16)`、`acosd(0.5)` 共 7 格 ML 侧从未测过 ⇒ 这 7 格只能作**回归护栏**（逐位不变），不作「对齐真值」证据。

### 2. 改前基线 vs 改后 raw（两套分开，基线未被覆盖）

| 探针 | 改前 r8（`raw-inv-baseline2\`） | 改后 E223E4F4（`raw-inv-after-r10\`） |
|---|---|---|
| `inv_after_probe`（35 格） | 1,403 B / LF 35 / `6C2CDA68FF5B750A70FCE4845C9ECDE42548B3CD46C8604DD7BE9E8F8D268ECF` | 1,561 B / LF 35 / `5C0FDCBCCA3A3D5ADC74AB296D6B763B756A50C579071CF11DE150617E21B2E4` |
| `newcells_tl_probe`（13 格） | 644 B / LF 13 / `CA81ED8764725A2E918A9F5299518C6AC860CF122C173FB3431D111ADAB99A8F` | 610 B / LF 13 / `3C2C687E0FBC0EE5CCA0276DBD2A1AA5DA17983A9EEDA7AFE4F66C9C1A94D62D` |
| `zerocells_tl_probe`（7 格） | 204 B / LF 7 / `BD2B89E9F983852361B3CD757C3B32A22F2261DBC58045613A9611F565ACDA9C` | 294 B / LF 7 / `48FD833E628F638A00FDD2E5488AC2B1BEAFA69C931DC2026F676AD528354C43` |

三个 stderr 均 `[VM … ms]` 单行（15 / 13 / 13 B），不是错误。三次运行 `EXIT` 全 `0`；被测物运行**前/后** sha 均等于 `E223E4F4…2396`（`SHA_MATCH_E223=True` / `SHA_MATCH_AFTER=True`）。

### 3. 逐格结果（三档，见 `AFTER-R10.md` §1–§3）

- **35 格**：**修复 15**（A1 A2 A4 B1 B2 C1 C2 C4 E2 E3 F1 F2 F4 F5 F6，改前 FAIL/错值 → 改后**逐位**等于真值）；**逐位不变 19**（A3 A5 B3 B4 B5 B6 B7 C3 C5 C6 C7 D1 D2 E1 E4 E5 F3 F7 F8，其中 D1/D2 仍 `NaN`，按裁定出 L2）；**tol 内 1 ulp 改善 1**（A6 `asin(-2)`，改前已 tol 内通过、非 FAIL）。
  ⚠️ 「行为变化 16 格」**≠**「16 格对齐」：**对齐只有 15 格**。
- **新格 13**：修复 8（C4 C5 M2 M4 M16 M17 M22 + M19 变好）、逐位不变 5（含控制组 `1/(-0)=-Inf`、`1/(0)=Inf`、`atan2(0,-0)=0`、M3、M18）。
- **`zero_small` 7 格**：修复 6（含 **`asin(1e-13)`** 这个新暴露受害格），N6 `asin(1e-10)` 本就不受害、逐位不变。
- **`isreal(asin(NAN))` 由 `0` → `1`** ⇒ 验收第 3 条成立；`asin(NaN)` 输出由 `(NaN,NaN)`（复数）变 `(NaN,0)`（实数）。
- **`Inf*1i` / `1i*Inf` 未动**（仍 `NaN`）：按裁定「出 L2、另立单」，本单**不修不测不猜**，**故意保持改动不动**。

### 4. 构建与日志（我侧独立复采）

- 计划任务 `TL_BUILD_R10`，bat 内容 = r8 原命令 `cargo.exe build -p tl-cli`，**未加 `-j`**；日志 `>>` 累积。
- `START` 行 = **L1**（失败轮）、**L221**（成功轮）；`EXIT=` 行 = **L220 `EXIT=101`**（失败轮）、**L336 `EXIT=0`** ⇒ 本次 EXIT 在最后一个 START 之后 ✓
- `L335: Finished \`dev\` profile [unoptimized + debuginfo] target(s) in 51m 45s`
- **分段计数（段内为主、整份为附）**：L221 之后 `^error` = **0**、`warning:` = **13**；整份 = `error` 8（全在 L221 前）+ `warning:` 18（= 段内 13 + 失败段 5）。
  13 条 = 7 条逐条 `deprecated` + 2 条 `value assigned … never read` + 4 条 `generated N warnings` 汇总（`runmat-gc` 1 / `execution-artifact` 2 / `accelerate` 4 / `core` 2）；**无一条 `-->` 指向本单 6 件**。
- 日志终值 18,566 B / `7B1D1BAABEA87F9DA92EC0B443B18E9E6140E40883C0CC267E4DF5E9B5F83980`。

### 5. 源码树状态（三档，逐句不同强度）

| 断言 | 证据 | 强度 |
|---|---|---|
| 本窗口 6 件被改 | 6 件 sha256 与 r8 改前值**不同**、与编译前 `SHA_PRECHECK` 记录**相同**（= 编的就是这 6 件） | **已证** |
| `ADDED=0 / REMOVED=0` | git `--porcelain -- third_party/runmat`：40 条全 ` M`、`??`=0、` D`=0（MinGit 2.55.0，绝对路径） | **已证** |
| 整树「只有这 6 件被改」= `CHANGED=6` | 需窗口前全树 sha 快照——**没拍**；git 的 40 是相对上次 commit 的累积（含 r8 及更早） | **不可证 → 未测量** |

**mtime 枚举只作检索记录、不进证据栏**：范围 `third_party\runmat` 下 `*.rs` 3,272 个、判据 mtime > `00:50:00`、命中 6 个；但「sha 差 ⇒ mtime 新」必然、「mtime 新 ⇒ sha 差」不必然，且这 6 件 mtime 是我为 `SHA_PRECHECK` **手动 touch** 出来的 ⇒ 双向失真（保留旧 mtime 的编辑看不见＝坑 87 反面；纯 touch 会被误判为改）。

### 6. 复现
```
powershell -NoProfile -ExecutionPolicy Bypass -File docs\review\2026-12-09-l2-elfun-inv-inf\scripts\run_after_r10.ps1
```
（脚本先校验被测物 sha == `E223E4F4…2396` 否则 `throw`，跑后再校验一次；`TENSORLAB_RUN_TIMEOUT_MS=180000`）

---

## 风险与阻塞

1. **连带的整树改动「未测量」**（中）：本窗口只证了「6 件被改」+「无新增/无删除」，「别处没动」**没有**窗口前快照可判。下一次开窗前须先冻结全树 `*.rs` sha 清单（零成本），否则 `CHANGED=N` 永远只能写「未测量」。
2. **D1/D2 `Inf*1i` / `1i*Inf` 仍未对齐**（中）：真值 `(0, ±Inf)`，TL 仍 `(NaN, Inf)`，根因在**标量复数乘法 `Inf*+0=NaN`**（值层/解释器），已判出 L2、另立单承接。本单**故意未动**。
3. **`atanh(-1e-16)` 残差 2 ulp**（低）：改后 `-1.0000000000000002e-16` vs 真值 `-9.9999999999999998e-17`，位级实测差 **2 ulp**。机械原因定位到 `f64::atanh`（Rust std `0.5*ln_1p(2x/(1-x))`）第一步除法按符号舍入不对称 + `y²/2` 修正项 = 0.81 ulp 跨舍入边界；`ln_1p` 内部逐位账**未能复现（标"推定"）**。登记不修。
4. **`acos`/`acosh`/`atanh` 同款 `ZERO_EPS=1e-12` 只诊断不改**（低，属**明知而留**）：`asin` 已保住 `1e-16`，而 `acos(1e-16)` 类小值仍会被抹零 ⇒ 同一套函数族内部**行为不一致**。此为 team-leader 明批的范围裁剪，须进差距登记。
5. **单位测不可构建**（中，环境性）：`cargo test -p runmat-runtime --lib` 在本环境 **324 errors**（vendored 缺 4 条 `include_str!` 的 `third_party\runmat\docs\` 文件、无 `[dev-dependencies]` tempfile、未启用 `runmat_accelerate`）⇒ 本单验收**只能**靠真二进制探针，`#[cfg(test)]` 里的用例无法在本环境执行。
6. **1 格真值靠旁证**（低）：`asind(-1e-16)` 未单独测，判据来自奇函数对称 + `acscd(-1e16)= -5.7295779513082318e-15` 同幅旁证，已在表中显式标注。
7. **上单遗留未闭环**（低）：`docs\review\2026-12-10-l2-sind-cosd-degree\EVIDENCE.md` 里 `WRAPUP-2026-12-10.md` 那行仍是旧的 22,031 B，实际 24,506 B，待纯追加追补（不就地改写）。

---

## 结论

**GO-WITH-RISK**

理由：改前判定的 FAIL 面在本单范围内已全部逐位对齐（15 格修复 + `isreal` 类判定纠正 + `zero_small` 小值/符号恢复），改前与真值一致的 19 格**逐位不变**（回归护栏成立），`D1/D2` 按裁定**未动且行为未变**，构建 `EXIT=0` 且段内 `error=0`、无 warning 指向本单文件。风险集中在「整树连带改动不可判（机制缺失，非本单引入）」「D1/D2 跨层缺陷待另立单」「`atanh` 2 ulp 与 `acos/acosh` 同款 `ZERO_EPS` 明知而留」三项，均已登记、均有明确承接方式。

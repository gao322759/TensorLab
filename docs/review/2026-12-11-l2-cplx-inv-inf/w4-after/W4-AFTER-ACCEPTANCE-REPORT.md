# W4 窗后验收报告（A+C 落地后首轮实跑）

日期：2026-12-20｜执行人：numeric-core-lead
依据：team-leader 2026-12-20 10:56:21（放行窗后验收序）＋ 10:57:34（第 1 步裁定：D1/D2 变化属预期内、放行第 2 步、追加 D1/D2 位探针）
**件性质**：只跑、只报告。未编译、未改源码/断言/尺子、未取 `target\` 指纹、未覆盖任何旧件。

---

## §0 结论摘要

| 项 | 结果 |
|---|---|
| 第 1 步 35 格护栏逐字节比 | 2 行变化（L21 `D1 Inf*1i`、L22 `D2 1i*Inf`：`re=NaN`→`re=0`，`im=Inf` 不变），33/35 逐字节同。leader 10:57 裁定：属预期内、从错变对，不判回退（基线为 pre-C 树采的，见 §2） |
| 追加位探针（D1/D2 `re` 符号位） | **D1/D2 的 `re` 为精确 `+0`（bits=0，`1/re=+Inf`），`im` 精确 `+Inf`（bits 0x7FF0000000000000）**——通过，未触发「若为 −0 立刻停」 |
| 第 2 步 RUN1 表 A（清单 10 格，`Inf*1i` 构造写法） | 改后逐位符 **8/10**（A1–A4、B1–B4）；**A5、B5 仍不记通过**（输入 `NaN*1i` 的 `re` 仍 NaN；输出 NaN 位模式异） |
| 第 2 步 RUN1 表 B（c 直构 10 格） | 改后逐位符 **8/10**（A1c–A4c、B1c–B4c）；**A5c、B5c 仍不记通过**（NaN 位模式异） |
| 第 2 步 RUN2 表 A2（清单 10 格） | 改后逐位符 **10/10**（含 `CMP-A7` 的 `re=−0` 与 `im` 1 ulp 两档均转逐位符） |
| 第 2 步 RUN2 表 B2（c 直构 10 格） | 改后逐位符 **10/10**（含 `CMP-A7c`） |
| 清单 20 格合计 | 改前：逐位符 3（B6/B7/B8）｜改后：**逐位符 18**（+15），值同/位模式异 2（A5/B5） |
| 补充 c 格 20 格合计 | 改前：逐位符 3（B6c/B7c/B8c）｜改后：**逐位符 18**（+15），值同/位模式异 2（A5c/B5c） |
| 「0 格由对变错」机械证明 | 改前对真值逐位符共 6 格（B6/B7/B8/B6c/B7c/B8c），改后这 6 格全部仍逐位符；**由对变错 = 0**（`EXPECT_N=0 / ACTUAL_N=0`，`VERDICT=ZERO_REGRESSION`） |

---

## §1 锚与输入物（实算；LF=0x0A 数，CR=0x0D 数，行数口径 B=LF+1）

| 项 | 路径 | BYTES | LF | CR | sha256 |
|---|---|---|---|---|---|
| 冻结 exe（唯一验收件） | `docs\review\2026-12-11-l5-field-assign-autocreate\exe-frozen\tensorlab-52e5a8b0.exe` | 180,810,752 | — | — | `52e5a8b0fd7b984850bb8453dd07a0d5cb9cbbeb9c3fdc7ee3b0ae4bcefbaa6a` |
| 护栏探针 | `.tmp\stage\inv\inv_after_probe.m` | 2,954 | — | — | `cda3c44cf1a12776315d2ae55f70f15faf15306f25ab6272351770911f37e24e` |
| 护栏基线（old，只读） | `docs\review\2026-12-09-l2-elfun-inv-inf\raw-inv-after-r10\inv_after_probe.stdout.bin` | 1,561 | 35 | 0 | `5c0fdcbcca3a3d5adc74ab296d6b763b756a50c579071cf11de150617e21b2e4` |
| 新增位探针脚本（TL） | `w4-after\w4_d12_bitprobe_tl.m` | 841 | 20 | 0 | `bc95e059bf373bf9aae02ff9860225f2ac993e35d5c150d1e9793c3b51230fed` |

- 冻结 exe 的 bytes/sha256/mtime（2026-12-20 10:03:30.496）与 leader 10:56 所报逐位相等。
- 四件 CMP 探针脚本（`truth\inv_inf_cmp_tl.m` / `inv_inf_cmp_c_tl.m` / `inv_inf_cmp2_tl.m` / `inv_inf_cmp2_c_tl.m`）**未改**，沿用 RUN1/RUN2 已登记原样（sha 见 RUN1 §6：`bee6fa10…73fe1f` / `8455de9d…83ae54`；RUN2 §6：`2675287d…47cfc8` / `8bea7df7…055c9e0b`）。
- 真值取自 `truth\ml_inv_inf_cmp*.out.txt`（R2026a，RUN1/RUN2 已落盘，本次复核三元组与 RUN1/RUN2 报告逐位相同，见 §10）。
- 跑前进程态：`Get-Process cargo,rustc,MATLAB` → `PROC_STATE=clean`；全程仅用冻结 exe，未触碰 `target\`。

---

## §2 第 1 步：35 格护栏探针 + 追加位探针

### 2.1 护栏逐字节比（详件 `W4-STEP1-GUARD-PROBE-RESULT.md`）

- 命令：`tensorlab-52e5a8b0.exe run "F:\软件开发\TensorLab\.tmp\stage\inv\inv_after_probe.m"` → `EXIT=0`；stderr 15 B = `[VM 1576.0 ms]`
- 输出：`w4-after\w4_inv_after_probe.stdout.bin` → **1,557 B / LF35 / CR0 / `b7fd81e220891afeb24d26ccf4eb6a3eba181b648a742341b6b58df5dce1d612`**
- 基线：1,561 B / LF35 / CR0 / `5c0fdcbc…e21b2e4`
- 比对：FIRST_DIFF_BYTE=1022（0-based）；delta −4 B；行数均 35；**只有 L21/L22 两行不同**，其余 33/35 行逐字节相同。
  - L21 `D1 Inf*1i         re=NaN im=Inf`（32 B / `523352a6…ee5ae3d49`）→ `D1 Inf*1i         re=0 im=Inf`（30 B / `a1ac6201…86435ff`）
  - L22 `D2 1i*Inf         re=NaN im=Inf`（32 B / `4011b21a…9ccc9696`）→ `D2 1i*Inf         re=0 im=Inf`（30 B / `89c640f6…1f608892`）
  - 每行 `NaN`(3 B)→`0`(1 B) = −2 B × 2 = −4 B，与 delta 吻合。
- **这两格「从错变对」（leader 10:57 裁定，记入本轮报告）**：D1=`Inf*1i`、D2=`1i*Inf` 的**输入构造**，变化正是 C（`times.rs:724` 规则 R）的直接后果——已立真值 `Inf*1i=(0,+Inf)`；基线那两行本就记为「仍 NaN，不算通过」。**不判为回退，也不向上报为「从对变错」**。
- **基线是 C 落地前（pre-C）的树采的**（`raw-inv-after-r10` 采于 2026-12-09，早于 A（12-20 02:34）与 C（12-20 08:55）两次改源码），故「35 格逐位不变」这条护栏对它不再适用；按新状况记录即可。

### 2.2 追加位探针：D1/D2 的 `re` 是否精确 `+0`（leader 10:57 批）

脚本 `w4-after\w4_d12_bitprobe_tl.m`（841 B / `bc95e059…2fed`）→ 输出 `w4-after\w4_d12_bitprobe_tl.out.txt`（220 B / LF13 / CR0 / `45ec44a002a74c47daccc08a4efc1431074b332c48ceba038b37d5888d5f605d`），`EXIT=0`，stderr 13 B=[VM 27.0 ms]。

| 测点 | 输出原文 | 读数 |
|---|---|---|
| `SC_pos0` / `SC_neg0`（自证：`typecast(0,-0,"uint64")`） | `0` / `9223372036854775808` | 探针能区分 ±0（`2^63 = 0x8000000000000000`） |
| `D1 re` / `im` | `re=0 im=Inf` | — |
| `D1_re_bits` | `0` | **符号位 0 ⇒ 精确 `+0`** |
| `D1_im_bits` | `9218868437227405312` | `0x7FF0000000000000` = 精确 `+Inf` |
| `D1_inv_re` / `D1_inv_im` | `Inf` / `0` | `1/+0=+Inf`（若为 −0 应为 −Inf）⇒ 再证 `+0` |
| `D2 re` / `im` | `re=0 im=Inf` | — |
| `D2_re_bits` | `0` | **符号位 0 ⇒ 精确 `+0`** |
| `D2_im_bits` | `9218868437227405312` | 精确 `+Inf` |
| `D2_inv_re` / `D2_inv_im` | `Inf` / `0` | 再证 `+0` |

**判读**：D1/D2 的 `re` 均为精确 `+0`（非 −0），`im` 为精确 `+Inf`，与真值 `Inf*1i=(0,+Inf)` 逐位一致。**未触发「若为 −0 立刻停」**，按 leader 指令继续第 2 步。

---

## §3 第 2 步 · RUN1 表 A —— 原表达式 10 格（`CMP-A1…A5` / `CMP-B1…B5`）

输出件 `w4-after\w4_tl_inv_inf_cmp.out.txt`（2,184 B / LF34 / CR0 / `0628cf97…65d5504`）。
判定口径：**OUT 行 + BITS 行**与 `truth\ml_inv_inf_cmp.out.txt`（真值）逐字节相等 = 「逐位符」；否则「不符」，**不降格**。

| 格 | 输入（改前 → 改后；ML 真值） | 改前输出 | 改后输出（bits） | MATLAB 真值 | 判定 |
|---|---|---|---|---|---|
| CMP-A1 `asin(Inf*1i)` | `inre=NaN,inim=Inf` → `inre=0,inim=Inf`（ML 同） | `(NaN,NaN)` | `(0, Inf)`（re_hi=0；im_hi=2146435072） | 同改后（逐位） | **符（逐位）** |
| CMP-A2 `asin(-Inf*1i)` | `inre=NaN,inim=-Inf` → `inre=0,inim=-Inf`（ML 同） | `(NaN,NaN)` | `(0, -Inf)`（im_hi=4293918720） | 同改后 | **符（逐位）** |
| CMP-A3 `asin(Inf+Inf*1i)` | `inre=NaN` → `inre=Inf,inim=Inf`（ML 同） | `(NaN,NaN)` | `(0.78539816339744828, Inf)`（re_lo=1413754136 re_hi=1072243195） | 同改后 | **符（逐位）** |
| CMP-A4 `asin((Inf*1i)*1i)` | `inre=NaN,inim=NaN` → `inre=-Inf,inim=0,ininvre=-0`（ML 同分量；`inisreal` TL 0 / ML 1，见 §8） | `(NaN,NaN)` | `(-1.5707963267948966, Inf)`（re_hi=3220775419） | 同改后（逐位） | **符（逐位）**（输出） |
| CMP-A5 `asin(NaN*1i)` | `inre=NaN,inim=NaN` → **仍 `(NaN,NaN)`**；ML `inre=0,inim=NaN,ininvre=Inf` | `(NaN,NaN)` | `(NaN,NaN)`，bits `0x7FF80000`×2 | `(NaN,NaN)`，bits `0xFFF80000`×2 | **不通过**（输入 `re` 仍 NaN；NaN 位模式异） |
| CMP-B1 `atanh(Inf*1i)` | `inre=0,inim=Inf`（ML 同） | `(NaN,NaN)` | `(0, 1.5707963267948966)`（im_lo=1413754136 im_hi=1073291771） | 同改后 | **符（逐位）** |
| CMP-B2 `atanh(-Inf*1i)` | `inre=0,inim=-Inf`（ML 同） | `(NaN,NaN)` | `(0, -1.5707963267948966)`（im_hi=3220775419） | 同改后 | **符（逐位）** |
| CMP-B3 `atanh(Inf+Inf*1i)` | `inre=Inf,inim=Inf`（ML 同） | `(NaN,NaN)` | `(0, 1.5707963267948966)` | 同改后 | **符（逐位）** |
| CMP-B4 `atanh((Inf*1i)*1i)` | `inre=-Inf,inim=0,ininvre=-0`（ML 同分量；`inisreal` TL 0 / ML 1） | `(NaN,NaN)` | `(-0, -1.5707963267948966)`（re_hi=2147483648=0x80000000） | 同改后（逐位） | **符（逐位）**（输出） |
| CMP-B5 `atanh(NaN*1i)` | `inre=NaN,inim=NaN` → 仍 `(NaN,NaN)`；ML `(0,NaN)` | `(NaN,NaN)` | `(NaN,NaN)`，bits `0x7FF80000`×2 | `(NaN,NaN)`，bits `0xFFF80000`×2 | **不通过**（同 A5） |

**表 A 判定**：**8/10 逐位符**（A1–A4、B1–B4）；**2/10 不通过**（A5、B5）。改前 10/10 断在输入构造（`Inf*1i`→`re=NaN`、输出全 `(NaN,NaN)`）。

---

## §4 第 2 步 · RUN1 表 B —— `complex(re,im)` 直构 10 格（`CMP-A1c…A5c` / `CMP-B1c…B5c`）

输出件 `w4-after\w4_tl_inv_inf_cmp_c.out.txt`（2,256 B / LF33 / CR0 / `570b581e…3506c1`）。10 格输入两侧本就逐位同（改前改后均同，10/10）。

| 格 | 表达式 | 改前输出 | 改后输出（bits） | MATLAB 真值 | 判定 |
|---|---|---|---|---|---|
| CMP-A1c | `asin(complex(0,Inf))` | `(NaN,NaN)` | `(0, Inf)`（im_hi=2146435072） | 同 | **符（逐位）** |
| CMP-A2c | `asin(complex(0,-Inf))` | `(NaN,NaN)` | `(0, -Inf)`（im_hi=4293918720） | 同 | **符（逐位）** |
| CMP-A3c | `asin(complex(Inf,Inf))` | `(NaN,NaN)` | `(0.78539816339744828, Inf)` | 同 | **符（逐位）** |
| CMP-A4c | `asin(complex(-Inf,0))` | `(NaN,NaN)` | `(-1.5707963267948966, Inf)` | 同 | **符（逐位）** |
| CMP-A5c | `asin(complex(0,NaN))` | `(NaN,NaN)` bits `0x7FF80000` | 同改前（不变） | `(NaN,NaN)` bits `0xFFF80000` | **不通过**（NaN 位模式异，值同） |
| CMP-B1c | `atanh(complex(0,Inf))` | `(NaN,NaN)` | `(0, 1.5707963267948966)` | 同 | **符（逐位）** |
| CMP-B2c | `atanh(complex(0,-Inf))` | `(NaN,NaN)` | `(0, -1.5707963267948966)` | 同 | **符（逐位）** |
| CMP-B3c | `atanh(complex(Inf,Inf))` | `(NaN,NaN)` | `(0, 1.5707963267948966)` | 同 | **符（逐位）** |
| CMP-B4c | `atanh(complex(-Inf,0))` | `(NaN,NaN)` | `(-0, -1.5707963267948966)`（re_hi=2147483648） | 同 | **符（逐位）** |
| CMP-B5c | `atanh(complex(0,NaN))` | `(NaN,NaN)` bits `0x7FF80000` | 同改前（不变） | `(NaN,NaN)` bits `0xFFF80000` | **不通过**（同 A5c） |

**表 B 判定**：**8/10 逐位符**（A1c–A4c、B1c–B4c）；**2/10 不通过**（A5c、B5c，同改前，仅 NaN 位模式异）。

---

## §5 第 2 步 · RUN2 表 A2 —— 原表达式 10 格（`CMP-A6…A10` / `CMP-B6…B10`）

输出件 `w4-after\w4_tl_inv_inf_cmp2.out.txt`（2,422 B / LF34 / CR0 / `f1ddf6a2…6a59dccc`）。输入 10/10 两侧逐位同（改前改后均同）。

| 格 | 表达式 | 改前输出 | 改后输出（bits） | MATLAB 真值 | 判定 |
|---|---|---|---|---|---|
| CMP-A6 | `asin(1e16*1i)` | `(NaN, Inf)` | `(0, 37.534508668464682)`（re_lo=0 re_hi=0；im_lo=3350281726 im_hi=1078117482） | 同 | **符（逐位）** |
| CMP-A7 | `asin(-1e16*1i)` | `(0 [+0], -37.534508668464674)`（im_lo=3350281725） | **`(-0, -37.534508668464682)`**（re_hi=2147483648；im_lo=3350281726 im_hi=3225601130） | 同 | **符（逐位）** — 见 §7 单列 |
| CMP-A8 | `asin(1+1e16*1i)` | `(NaN, Inf)` | `(9.9999999999999998e-17, 37.534508668464682)`（re_lo=2547550652 re_hi=1016910514；im_lo=3350281726） | 同 | **符（逐位）** |
| CMP-A9 | `asin(Inf+1i)` | `(NaN,NaN)` | `(1.5707963267948966, Inf)`（re_lo=1413754136 re_hi=1073291771；im_hi=2146435072） | 同 | **符（逐位）** |
| CMP-A10 | `asin(Inf+1e16*1i)` | `(NaN,NaN)` | `(1.5707963267948966, Inf)` | 同 | **符（逐位）** |
| CMP-B6 | `atanh(1e16*1i)` | `(0, 1.5707963267948966)` | 同改前（不变） | 同 | **符（逐位）**（改前已符） |
| CMP-B7 | `atanh(-1e16*1i)` | `(0, -1.5707963267948966)` | 同改前（不变） | 同 | **符（逐位）**（改前已符） |
| CMP-B8 | `atanh(1+1e16*1i)` | `(0, 1.5707963267948966)` | 同改前（不变） | 同 | **符（逐位）**（改前已符） |
| CMP-B9 | `atanh(Inf+1i)` | `(NaN,NaN)` | `(0, 1.5707963267948966)` | 同 | **符（逐位）** |
| CMP-B10 | `atanh(Inf+1e16*1i)` | `(NaN,NaN)` | `(0, 1.5707963267948966)` | 同 | **符（逐位）** |

**表 A2 判定**：**10/10 逐位符**（改前 3/10 逐位符：B6/B7/B8）。

---

## §6 第 2 步 · RUN2 表 B2 —— c 直构 10 格（`CMP-A6c…A10c` / `CMP-B6c…B10c`）

输出件 `w4-after\w4_tl_inv_inf_cmp2_c.out.txt`（2,485 B / LF33 / CR0 / `0f8ef75d…1bffcc8`）。输入 10/10 两侧逐位同。

| 格 | 表达式 | 改前输出 | 改后输出（bits） | MATLAB 真值 | 判定 |
|---|---|---|---|---|---|
| CMP-A6c | `asin(complex(0,1e16))` | `(NaN, Inf)` | `(0, 37.534508668464682)`（im_lo=3350281726 im_hi=1078117482） | 同 | **符（逐位）** |
| CMP-A7c | `asin(complex(0,-1e16))` | `(0, -37.534508668464674)`（im_lo=3350281725） | `(0, -37.534508668464682)`（re_hi=0；im_lo=3350281726 im_hi=3225601130） | 同 | **符（逐位）** |
| CMP-A8c | `asin(complex(1,1e16))` | `(NaN, Inf)` | `(9.9999999999999998e-17, 37.534508668464682)` | 同 | **符（逐位）** |
| CMP-A9c | `asin(complex(Inf,1))` | `(NaN,NaN)` | `(1.5707963267948966, Inf)` | 同 | **符（逐位）** |
| CMP-A10c | `asin(complex(Inf,1e16))` | `(NaN,NaN)` | `(1.5707963267948966, Inf)` | 同 | **符（逐位）** |
| CMP-B6c | `atanh(complex(0,1e16))` | `(0, 1.5707963267948966)` | 不变 | 同 | **符（逐位）**（改前已符） |
| CMP-B7c | `atanh(complex(0,-1e16))` | `(0, -1.5707963267948966)` | 不变 | 同 | **符（逐位）**（改前已符） |
| CMP-B8c | `atanh(complex(1,1e16))` | `(0, 1.5707963267948966)` | 不变 | 同 | **符（逐位）**（改前已符） |
| CMP-B9c | `atanh(complex(Inf,1))` | `(NaN,NaN)` | `(0, 1.5707963267948966)` | 同 | **符（逐位）** |
| CMP-B10c | `atanh(complex(Inf,1e16))` | `(NaN,NaN)` | `(0, 1.5707963267948966)` | 同 | **符（逐位）** |

**表 B2 判定**：**10/10 逐位符**（改前 3/10：B6c/B7c/B8c）。

---

## §7 `CMP-A7` 单列（leader 要求：`re=−0` 档 / `im` 1 ulp 档）

| 项 | 改前（r14e 冻结 exe） | 改后（52e5a8b0） | MATLAB R2026a 真值 |
|---|---|---|---|
| 输入 `-1e16*1i` | `inre=-0 inim=-1e16 ininvre=-Inf` | 同（不变） | 同（逐位） |
| 输出 `re` | `+0`（BITS `re_lo=0 re_hi=0`） | **`−0`**（BITS `re_lo=0 re_hi=2147483648` = `0x80000000`） | **`−0`**（同 bits） |
| 输出 `im` | `-37.534508668464674`（`im_lo=3350281725`） | **`-37.534508668464682`**（`im_lo=3350281726 im_hi=3225601130`） | 同改后（逐位） |
| 判定 | 不符（`re` 丢 −0；`im` 低 1 ulp） | **逐位符** | — |

- `re=−0` 档：A 中「短路值不过 `zero_small`」的取向在此生效，`-0` 未被清成 `+0`，与真值逐位相同。
- `im` 1 ulp 档：`im` 由 `-37.534508668464674` 转为 `-37.534508668464682`，与真值逐位相同（原低 1 ulp 差消失）。
- 对照 `CMP-A7c`（直构 `complex(0,-1e16)`）：改前 `(0, -37.534508668464674)` → 改后 `(0, -37.534508668464682)`（`im_lo=3350281726`），`re=+0` 两侧同 ⇒ 逐位符。

---

## §8 仍不通过 / 需登记的差异（不降格）

1. **`CMP-A5` / `CMP-B5`（清单 2 格）**：输入 `NaN*1i` 改后仍为 `(NaN, NaN)`（ML `(0, NaN)`）；输出 `(NaN,NaN)` 值同、**NaN 位模式异**（TL `0x7FF80000` 正静 NaN；ML `0xFFF80000` 负静 NaN）。属既有另立项（`NaN*1i` 不被规则 R 覆盖；NaN 位模式差），**不记通过、不并入本单结论**。
2. **`CMP-A5c` / `CMP-B5c`（c 格 2 格）**：输入两侧同（`complex(0,NaN)`）；输出值同、**NaN 位模式异**（同上）。改前改后相同，属既有另立项。
3. **`CMP-A4` / `CMP-B4` 输入侧 `isreal` 标志**：输入值分量两侧逐位同（`inre=-Inf inim=0 ininvre=-0`），但输入 `isreal`：TL `0` / ML `1`（ML 的 `(Inf*1i)*1i` 折叠为实标量）。改前 TL 也是 `0`（非新增）；输出侧（OUT+BITS）逐位符。如实登记，不判本单失败、不并入本单结论。
4. **输入构造侧**：`Inf*1i`、`-Inf*1i`、`Inf+Inf*1i`、`(Inf*1i)*1i`、`1e16*1i` 等改后输入均与真值逐位同（表 A/A2 的 IN 行除上条 `isreal` 外均 `True`）；`NaN*1i` 仍不同。

---

## §9 计数与「0 格由对变错」机械证明

机械比对（PowerShell，按 `OUT|cell` 与 `BITS|cell` 两行同时等于 ML 为「逐位符」；改前 = `truth\tl_*.out.txt`，改后 = `w4-after\w4_tl_*.out.txt`，真值 = `truth\ml_*.out.txt`）：

| 批 | N | 改前逐位符 | 改后逐位符 | 由对变错 | 由错变对 | 改后不通过 |
|---|---|---|---|---|---|---|
| RUN1-A（清单 10） | 10 | 0 | **8** | 0 | 8 | `CMP-A5, CMP-B5` |
| RUN1-B(c)（c 10） | 10 | 0 | **8** | 0 | 8 | `CMP-A5c, CMP-B5c` |
| RUN2-A2（清单 10） | 10 | 3 | **10** | 0 | 7 | — |
| RUN2-B2(c)（c 10） | 10 | 3 | **10** | 0 | 7 | — |
| **合计（40 格）** | 40 | 6 | **36** | **0** | 30 | 4（A5/B5/A5c/B5c） |

```
REGRESSION|EXPECT_N=0|ACTUAL_N=0|VERDICT=ZERO_REGRESSION
```

- 清单 20 格（A1–A10、B1–B10）：改前 3 逐位符 / 15 不符 / 2 值同位模式异 → 改后 **18 逐位符** / 0 硬失败 / **2 不通过**（A5、B5，值同 NaN、位模式异，且输入 `re` 仍 NaN）。
- 补充 c 格 20 格：改前 3 / 15 / 2 → 改后 **18 逐位符** / 0 / **2 不通过**（A5c、B5c，NaN 位模式异）。
- 未把任何 FAIL 降格为 pass；A5/B5/A5c/B5c 保持「不通过」登记。

---

## §10 本轮落盘件三元组（`w4-after\` 下，逐件自算；LF=0x0A，CR=0x0D；行数口径 B=LF+1）

| 文件 | bytes | LF | CR | sha256 |
|---|---|---|---|---|
| `W4-STEP1-GUARD-PROBE-RESULT.md` | 4,307 | 54 | 0 | `a0007c0b4994af532916164e71082cecb4531eb34fab8b20815fac7d98d78282` |
| `w4_inv_after_probe.stdout.bin` | 1,557 | 35 | 0 | `b7fd81e220891afeb24d26ccf4eb6a3eba181b648a742341b6b58df5dce1d612` |
| `w4_inv_after_probe.stderr.txt` | 15 | 1 | 0 | `8eb44e3fde385aa57d124fdd052568dca06cf4c7230113e97f5f60e84ea656d6` |
| `w4_d12_bitprobe_tl.m` | 841 | 20 | 0 | `bc95e059bf373bf9aae02ff9860225f2ac993e35d5c150d1e9793c3b51230fed` |
| `w4_d12_bitprobe_tl.out.txt` | 220 | 13 | 0 | `45ec44a002a74c47daccc08a4efc1431074b332c48ceba038b37d5888d5f605d` |
| `w4_d12_bitprobe_tl.err.txt` | 13 | 1 | 0 | `0172a413460d81d8fe528469724960eac357195838891e87c6673c3aca1eb2ff` |
| `w4_tl_inv_inf_cmp.out.txt` | 2,184 | 34 | 0 | `0628cf974a93db2225a4a4259abad2e5edcec88a2456d0c2428d45d6b65d5504` |
| `w4_tl_inv_inf_cmp.err.txt` | 14 | 1 | 0 | `2e490da637b9b4f7737a9138d29d7b1cb313fa2438d42ff30c59dd1f952b1909` |
| `w4_tl_inv_inf_cmp_c.out.txt` | 2,256 | 33 | 0 | `570b581e4a575c53ca031f23f380fe9e97ef99043a77400acb90dbec903506c1` |
| `w4_tl_inv_inf_cmp_c.err.txt` | 13 | 1 | 0 | `ce7f825064b5e7bf1d450b4885ea834a99acc8306f6a389766f11d0a6c4d7432` |
| `w4_tl_inv_inf_cmp2.out.txt` | 2,422 | 34 | 0 | `f1ddf6a281424ed3a25d5b5e0992a5f7793525822e4ebbfc65ee2bea6a59dccc` |
| `w4_tl_inv_inf_cmp2.err.txt` | 13 | 1 | 0 | `17f629143f1f347d71dda1e15fb9ea7db3d1409e714be8af1ea2f13615e89b94` |
| `w4_tl_inv_inf_cmp2_c.out.txt` | 2,485 | 33 | 0 | `0f8ef75dc6d989e2e29c96f59616c0e9dec13ae8867ae5277c7d96cb21bffcc8` |
| `w4_tl_inv_inf_cmp2_c.err.txt` | 13 | 1 | 0 | `b7d50fd7e38871af4de799fbdab1894fcca90b778662604a5e69a3bc315a09e2` |

对照件（只读，未改）三元组（本次复核，与 RUN1/RUN2 报告一致）：

| 文件（`truth\`） | bytes | LF | CR | sha256 |
|---|---|---|---|---|
| `tl_inv_inf_cmp.out.txt`（改前） | 2,074 | 34 | 0 | `ad508325ae5a42f92e1416d0c9b27b9892751893302883cf3595c6d41d7bd2ac` |
| `tl_inv_inf_cmp_c.out.txt`（改前） | 2,130 | 33 | 0 | `ce8228b263a98301de5de2d42851c59b22024713e7b90d2ce9018c6c147b3cf7` |
| `tl_inv_inf_cmp2.out.txt`（改前） | 2,226 | 34 | 0 | `a4310139ce204836b8c2693417d41a7f1b477c9e4896288201773b944be6b102` |
| `tl_inv_inf_cmp2_c.out.txt`（改前） | 2,300 | 33 | 0 | `e4b34f872d2936e2a0716b9a36c920cd4238e5db73dee09f78da647d5ffb1cea` |
| `ml_inv_inf_cmp.out.txt`（真值） | 2,232 | 34 | 34 | `54f847ea9d5530c763e238f66d21d55f07f97a18f72cb4084362654b4e55dbd9` |
| `ml_inv_inf_cmp_c.out.txt`（真值） | 2,307 | 33 | 33 | `5b2efa42e575deefc78fef8fe42ec45abb837a05c84b08fc379681152953b687` |
| `ml_inv_inf_cmp2.out.txt`（真值） | 2,474 | 34 | 34 | `11a3022a37ce93956c91dd93f95c8cda8688b4fda8222628932f1697978830fe` |
| `ml_inv_inf_cmp2_c.out.txt`（真值） | 2,536 | 33 | 33 | `20536defada6c419f50f7abcc1777f8679528adc3bf3f1de2625ac01ae036cbf` |

---

## §11 合规

- 只用冻结 exe `tensorlab-52e5a8b0.exe`；未用 `target\` 原件、未取 `target\` 任何指纹、未编译。
- 未改任何源码（`asin.rs`/`atanh.rs`/`times.rs` 未动）、未改断言/用例/探针脚本；旧件全部未覆盖（本轮全部新名，落 `w4-after\`）。
- MATLAB 真值沿用 RUN1/RUN2 已落盘的 `truth\ml_*.out.txt`（R2026a），本次未重跑 MATLAB、未改真值文件；两侧读数分文件保存。
- 未把 FAIL 降格；A5/B5/A5c/B5c 保持不通过并如实登记。
- 本报告自身三元组：写入后实测，见交付消息（本件不自报未测值）。

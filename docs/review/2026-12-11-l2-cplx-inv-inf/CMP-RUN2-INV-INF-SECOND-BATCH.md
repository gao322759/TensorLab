# CMP-RUN2 — 第二批实跑：`CMP-A6…A10` / `CMP-B6…B10`（剩余 10 格）

**件性质**：实跑段（第二批），按 Leader 2026-12-19 22:12:05 放行；口径同 RUN1。只跑、只报告。
**未改**任何源码/断言；**未跑** `cargo`/`rustc`/`link`/`cl`；**未取** `target\` 任何指纹；**未用** `target\debug\tensorlab.exe`。
**时间基准**：`TZ=China Standard Time (+08:00)`；实跑时段 2026-12-19 22:12–22:13。

---

## §0 锚

| 项 | 值 |
|---|---|
| TL exe | `F:\软件开发\TensorLab\docs\review\2026-12-11-l5-field-assign-autocreate\exe-frozen\tensorlab-380bf0df.exe`（与 RUN1 同一文件；22:10 自算 180,862,464 B / sha256 `380bf0df2ab70f442a2b4ab8afab5d0617bf3fc53883e0e71d8813488705d07f`） |
| MATLAB | `D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe`；`MATLABVER=26.1.0.3203278 (R2026a)` |
| 跑前进程态 | `Get-Process cargo,rustc,MATLAB` 无输出 |

---

## §1 命令行原文与退出码

```
MATLAB 侧（两次）："D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" -sd "C:\tmp_mlprobe" -batch inv_inf_cmp2
                   "…\MATLAB.exe" -sd "C:\tmp_mlprobe" -batch inv_inf_cmp2_c      → EXIT=0 / EXIT=0；err 0 B
TL 侧（两次）：   "…\exe-frozen\tensorlab-380bf0df.exe" run "…\truth\inv_inf_cmp2_tl.m"
                   "…\tensorlab-380bf0df.exe" run "…\truth\inv_inf_cmp2_c_tl.m"   → EXIT=0 / EXIT=0；
                   stderr 各 14 B = `[VM 112.0 ms]` / `[VM 105.0 ms]`
```

换行：MATLAB `.out` CRLF（LF 34 / CR 34、LF 33 / CR 33），TL `.out` 纯 LF。
**已知笔误（探针文本，不改判读）**：`inv_inf_cmp2_c.m` 的 CMP-B10c 输入行把 `inisreal=` 打成 `isreal=`（两侧同文件同笔误，值本身 `0` 正确）。

---

## §2 表 A2 —— 原表达式 10 格（`1e16*1i` / `Inf+1i` 等，按清单原文）

**输入侧 10/10 两侧逐位相同**（本批构造未受 RUN1 的 `0·Inf` 缺陷影响）：
`1e16*1i=(0,+1e16)`、`-1e16*1i=(-0,-1e16)`、`1+1e16*1i=(1,1e16)`、`Inf+1i=(+Inf,1)`、`Inf+1e16*1i=(+Inf,1e16)`。

| 格 | 表达式 | 预期（已确立来源） | TL 实测（r14e 冻结 exe） | MATLAB 实测（本次，真值首登） | 判定 |
|---|---|---|---|---|---|
| CMP-A6 | `asin(1e16*1i)` | **未确立**；纸面静态预测：`re` 因 `0*(-Inf)` 出 `NaN`；`im` 待定 | `re=NaN im=Inf`；bits `re 0/0xFFF80000 im 0/0x7FF00000` | `re=0 im=37.534508668464682`；bits `re 0/0 im lo=3350281726 hi=1078117482` | **不符**（两个分量都错） |
| CMP-A7 | `asin(-1e16*1i)` | **未确立**；纸面：同 A6 镜像 | `re=0`（bits `hi=0`，+0）`im=-37.534508668464674`（lo `3350281725`） | `re=-0`（bits `hi=0x80000000`）`im=-37.534508668464682`（lo `3350281726`） | **不符**（`re` 丢 `-0`；`im` 低 1 ulp） |
| CMP-A8 | `asin(1+1e16*1i)` | **未确立**；纸面：未推 | `re=NaN im=Inf` | `re=9.9999999999999998e-17 im=37.534508668464682` | **不符** |
| CMP-A9 | `asin(Inf+1i)` | **未确立**；纸面：`(NaN, …)` 级别，具体未推 | `re=NaN im=NaN` | `re=1.5707963267948966 im=Inf` | **不符** |
| CMP-A10 | `asin(Inf+1e16*1i)` | **未确立**；纸面：未推 | `re=NaN im=NaN` | `re=1.5707963267948966 im=Inf` | **不符** |
| CMP-B6 | `atanh(1e16*1i)` | **未确立**；纸面静态预测：**不**出 NaN，`(≈0, ≈π/2)` | `re=0 im=1.5707963267948966`；bits `re 0/0 im lo=1413754136 hi=1073291771` | 同左（逐位相同） | **符（逐位）** |
| CMP-B7 | `atanh(-1e16*1i)` | **未确立**；纸面：同 B6 镜像 | `re=0 im=-1.5707963267948966`；bits `re 0/0 im lo=1413754136 hi=3220775419` | 同左（两侧 `re` 均为 `+0`） | **符（逐位）** |
| CMP-B8 | `atanh(1+1e16*1i)` | **未确立**；纸面：未推 | `re=0 im=1.5707963267948966` | 同左（逐位相同） | **符（逐位）** |
| CMP-B9 | `atanh(Inf+1i)` | **未确立**；纸面：`(NaN, …)` 级别 | `re=NaN im=NaN` | `re=0 im=1.5707963267948966` | **不符** |
| CMP-B10 | `atanh(Inf+1e16*1i)` | **未确立**；纸面：未推 | `re=NaN im=NaN` | `re=0 im=1.5707963267948966` | **不符** |

**表 A2 判定**：输入 **10/10 同**；输出 **3/10 符（CMP-B6/B7/B8，逐位）、7/10 不符**。

**静态预测对照（只记结果）**：
- `CMP-B6`「不出 NaN，`(≈0, ≈π/2)`」→ **成立**，且与 MATLAB 逐位相同（`(0, 1.5707963267948966)`）。
- `CMP-A6`「`re` 出 `NaN`」→ TL 确实 `re=NaN`，但 **`im=+Inf`**（预测「待定」），MATLAB 为 `(0, 37.53…)`。
- 不对称性再现：`+1e16*1i`（A6）崩成 `(NaN,Inf)`，`-1e16*1i`（A7）**不崩**（给出有限值），但带 `-0` 与 1 ulp 两处小差 ⇒「两象限都要验」在本批再次成立。

---

## §3 表 B2 —— `complex(re,im)` 直构补充 10 格（标 `c`）

**结果与表 A2 逐位相同**，唯一差异是 `CMP-A7c`（直构输入 `re=+0`，不像 `-1e16*1i` 的 `re=-0`）：

| 格 | 表达式 | TL 实测 | MATLAB 实测 | 判定 |
|---|---|---|---|---|
| CMP-A7c | `asin(complex(0,-1e16))` | `re=0 im=-37.534508668464674`（`re` bits `hi=0`；im lo `3350281725`） | `re=0 im=-37.534508668464682`（`re` bits `hi=0`；im lo `3350281726`） | **不符（仅 `im` 低 1 ulp）** |

其余 9 格（`A6c/A8c/A9c/A10c/B6c/B7c/B8c/B9c/B10c`）与表 A2 对应行逐位相同（含 3 格逐位符 / 6 格不符）。⇒ `A7` 的 `-0` 差异**只来自输入 `-0` 未被保留到输出**（MATLAB 对 `-1e16*1i` 保持 `-0`，对 `complex(0,-1e16)` 给 `+0`；TL 两者都给 `+0`）。

---

## §4 计数

| 项 | 值 |
|---|---|
| 本批跑的清单格 | 10（`CMP-A6…A10`、`CMP-B6…B10`） |
| 表 A2：输入不符 | 0 / 10 |
| 表 A2：输出逐位符 | **3 / 10**（B6 / B7 / B8） |
| 表 A2：输出不符 | **7 / 10**（A6、A7、A8、A9、A10、B9、B10） |
| 其中 `NaN`/`Inf` 级硬失败 | **6 格**：A6、A8 为 `re=NaN, im=+Inf`（2 格）；A9、A10、B9、B10 为 `(NaN,NaN)`（4 格） |
| 其中「小差」不符 | 1 格：`CMP-A7`（`re` 丢 `-0`；`im` 低 1 ulp）；6 + 1 = 7 不符，与上表一致 |
| 补充 `c` 格 | 10 格：9 格与 A2 同；A7c 只差 1 ulp |

**累计（清单 20 格，现已全部跑过）**：

| 批 | 格数 | 输入 | 输出符 | 输出不符 |
|---|---|---|---|---|
| RUN1（A1–A5 / B1–B5） | 10 | **10/10 断于 `Inf*1i` 构造** | 0（2 格仅 NaN 值同、位模式异） | 8（+2 NaN 值同不记通过） |
| RUN2（A6–A10 / B6–B10） | 10 | 10/10 同 | **3**（B6/B7/B8，逐位） | **7** |
| 清单合计 | **20** | —— | 3 | 15（+2 NaN 值同） |

**剩余「待跑·未验证」的清单格：0 格。**（补充 `c` 格 20 格不属清单格，单列。）

---

## §5 未做 / 合规

- 未跑 `cargo`/`rustc`/`link`/`cl`；未取 `target\` 指纹；未用 `target\debug\tensorlab.exe`。
- 未改任何源码（`resolve.rs`、`plotting.rs`、`shape.rs` 均未动）；未改任何断言/用例；未改纸面件与 RUN1 报告。
- 对不符只报告，**未改断言、未下修法结论**；`-0` 丢失、`NaN` 位模式、1 ulp 等是否算对齐项，**留 Leader 判**（不并入本单）。

---

## §6 落盘三元组（`truth\` 下，本次新增 12 件，逐件自算；LF=0x0A 计数，CR=0x0D 计数）

| 文件 | bytes | LF | CR | sha256 |
|---|---|---|---|---|
| `inv_inf_cmp2.m` | 4,823 | 66 | 0 | `2675287de50896e7618c263765fe7f68e0eb7676ebac3c0608a684e76147cfc8` |
| `inv_inf_cmp2_tl.m` | 4,823 | 66 | 0 | `2675287de50896e7618c263765fe7f68e0eb7676ebac3c0608a684e76147cfc8` |
| `inv_inf_cmp2_c.m` | 4,936 | 65 | 0 | `8bea7df7813d592c72ae1dc57000b8931e0d9ae5f185b8b59d1002e7055c9e0b` |
| `inv_inf_cmp2_c_tl.m` | 4,936 | 65 | 0 | `8bea7df7813d592c72ae1dc57000b8931e0d9ae5f185b8b59d1002e7055c9e0b` |
| `ml_inv_inf_cmp2.out.txt` | 2,474 | 34 | 34 | `11a3022a37ce93956c91dd93f95c8cda8688b4fda8222628932f1697978830fe` |
| `ml_inv_inf_cmp2.err.txt` | 0 | 0 | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `tl_inv_inf_cmp2.out.txt` | 2,226 | 34 | 0 | `a4310139ce204836b8c2693417d41a7f1b477c9e4896288201773b944be6b102` |
| `tl_inv_inf_cmp2.err.txt` | 14 | 1 | 0 | `a1926097a3c878ccb625f24d9e09c38f93d24bd8c07bec92a91d7d9db8f053e3` |
| `ml_inv_inf_cmp2_c.out.txt` | 2,536 | 33 | 33 | `20536defada6c419f50f7abcc1777f8679528adc3bf3f1de2625ac01ae036cbf` |
| `ml_inv_inf_cmp2_c.err.txt` | 0 | 0 | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `tl_inv_inf_cmp2_c.out.txt` | 2,300 | 33 | 0 | `e4b34f872d2936e2a0716b9a36c920cd4238e5db73dee09f78da647d5ffb1cea` |
| `tl_inv_inf_cmp2_c.err.txt` | 14 | 1 | 0 | `303b31d3457792270a2347a2f3ef05c3a0fbec6f7beee8f49c59d3aa6c4126f8` |

本报告自身三元组见交付消息（写入后实测）。

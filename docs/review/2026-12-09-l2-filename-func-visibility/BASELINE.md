# FILENAME 单 · 改前基线（冻结 exe 实跑）

生成：2026-12-09 22:45 · numeric-core-lead
对应单：`TL-L2-FILENAME-FUNC-VISIBILITY`
跑法脚本：`.tmp\k13\fname-baseline-20261209-2240\baseline_fname.ps1`
输出原件：`.tmp\k13\fname-baseline-20261209-2240\out\*.stdout.bin` / `*.stderr.bin`
状态：**本次跑完即冻结，此后本文件与 `out\` 只读**（Leader 22:37 要求 4）

---

## 0 被测物与前置校验（原文）

```
REPO=F:\软件开发\TensorLab
EXE_BYTES=180847104
EXE_SHA=BB986306A5732A154D307AFDEE85AD4931A30773B3AAD7C7F3CA8D8330CD79DE
EXE_SHA_MATCH=True
```
- exe：`target\debug\tensorlab.exe`，mtime `2026-12-09 08:44:36.129`，**未构建**（脚本内先比 sha，不符即 throw）
- 跑法：`tensorlab.exe run "<script 绝对路径>"`，`WorkingDirectory = 仓库根`，`TENSORLAB_RUN_TIMEOUT_MS=90000`
- 环境：Windows PowerShell 5.1，`-ExecutionPolicy Bypass -File`；**无并发 MATLAB**（本次未启动 MATLAB）

---

## 1 四格原文 + exit code + 三元组

### C1 `a 布局`（目录只有 `fnA.m`：`y = x + 100`）
```
EXIT=0 MS=3331
C1_START
C1_WHICH ['fnA' not found.]
C1_CALL 103
C1_END
```
- stdout 56 B / `3DA6F78A210B899449DF4C38700E8F51A7BCEFF5EC2200EE16E45F2F1397DE84`
- stderr 15 B / `A401880836A61328AB3A81822A1AB9B8FE86CB5C052C935371B7F65553079AF2`（内容 `[VM 2976.0 ms]`）

### C2 `g5 布局`（`fnA.m` 同 C1 + `zb_dup.m` 内声明 `function y = fnA(x); y = x + 500;`）
```
EXIT=0 MS=3770
C2_START
C2_WHICH ['fnA' not found.]
C2_CALL 503
C2_END
```
- stdout 56 B / `92E23C02D7F8D5B1F64E9B946147D9D404EDE5EFB334F379FA6F4B2109D6ABF3`
- stderr 15 B / `28C5D54B4CE24334784084D2CF4DC5596B880865A384A9B1646625DF9977A8B3`（内容 `[VM 3461.0 ms]`）

### C3 `docs 调用方 cell_m9`（`docs\review\2026-12-07-emptyarg-singleout-cells\cell_m9.m`，同目录有 companion `cell_myprobe.m`）
```
EXIT=0 MS=524
M9_START
MYPROBE_NARGIN 5 lb_empty=1 ub_empty=1 opt_empty=1
MYPROBE_CALLED 1
M9_OK y=0
M9_END
```
- stdout 94 B / `345982114BA9CE9A05C2D7E23CBEEAE938B85D9E7B439092FC08A07390F9ECCD`
- stderr 13 B / `1B1CB5A328461C3FAFD16DFB791BB3C878C84421CC6A7C4E10D7DE83A01DFD99`（内容 `[VM 72.0 ms]`）

### C4 `local 名外部可见性`（6 个清单 B 的 local 名，从无关目录裸调 `which`/`exist`）
```
EXIT=0 MS=47489
C4_START
C4_WHICH bilinear_sub ['bilinear_sub' not found.]
C4_EXIST bilinear_sub 0
C4_WHICH sub_poly ['sub_poly' not found.]
C4_EXIST sub_poly 0
C4_WHICH inv_bilinear ['inv_bilinear' not found.]
C4_EXIST inv_bilinear 0
C4_WHICH fcdf_one ['fcdf_one' not found.]
C4_EXIST fcdf_one 0
C4_WHICH run_workload ['run_workload' not found.]
C4_EXIST run_workload 0
C4_WHICH tl_bench_loop ['tl_bench_loop' not found.]
C4_EXIST tl_bench_loop 0
C4_END
```
- stdout 439 B / `34B1392410F40B71195238669FD4AB50F3904445239BAA85A9D19C21D40B7F2B`
- stderr 16 B / `4502F4AEF1827803541EA3DA87DB7FA51AB4C3026DD0A5AEB1ED30A3A9141DE5`（内容 `[VM 47081.0 ms]`）

### C7 分层门（**跑的是已存在的 `target\debug\xtask.exe`，未调用 cargo，未构建**）
```
XTASK_BYTES=800768
XTASK_SHA=34C0C1D8B0FF8E56C86B9F2E9BC2987D4A6D973B34B53F7B3E9EE1953067D5E2
EXIT=0
xtask layers: OK (13 manifests, 54 dependency edges checked)
  crates: tl-cli, tl-commands, tl-desktop, tl-interpreter, tl-jit, tl-kernel, tl-linalg, tl-mcp-server, tl-mesh, tl-mex, tl-parser, tl-toolbox, tl-types
  layering invariants hold
```
- stdout 241 B / `4605DC4DD95A988398109A8F841BAAA411BE9CCBC9BA61FAD7F5BBC685FC7C28`
- stderr 0 B / `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855`

---

## 2 判据值钉死（改前真值）

| 观测 | 改前真值 |
|---|---|
| C1 `fnA(3)`（a 布局） | **103** |
| C2 `fnA(3)`（g5 布局，`fnA.m` 与声明同名函数的 `zb_dup.m` 并存） | **503** |
| C3 `cell_m9` | EXIT 0，`M9_OK y=0` |
| C4 六个 local 名 | `which` 全 `not found`、`exist` 全 `0` |
| C7 layers | `OK`，13 manifests / 54 edges，违规边 0 |

**可证伪声明（先写下，后跑）**：`103` 与 `503` 是 A 方案落地后「行为是否改变」的判据值。
- 若 A 落地后 g5 实测**不是** 103 也**不是** 503（例如变成 `UndefinedFunction` 或别的数），说明我对 A 的机制理解有误，**方案须重审**；
- 若 g5 仍为 503，则 §11.1 的「同文件 local 优先」推论判错（A 只解决可见性、未解决优先级），亦须重审。

---

## 3 为什么本基线对 A / B 均有效

1. 全部 5 格**不观测任何实现细节**，只观测 MATLAB 语义层面的可观测输出（调用返回值 / `which` / `exist` / `layers` 计数），**A 与 B 都改变这些观测量**；
2. 四格脚本与布局由我独立构造（C1/C2 在 `c1_a` / `c2_g5`，C4 在 `c4_localvis`），**不含任何 A 或 B 的实施假设**——没有引用「合成 owner 域」「解析期守卫」等任何方案内部结构；
3. 基线值取自**冻结 exe**，与**将来用哪套实现无关**：改后复跑同一批脚本即可；换方案的唯一影响是「改后值不同」，不影响基线本身的有效性；
4. 因此若将来选 B，有人质疑「基线是不是按 A 写的」，可指向本节的 1–3 条与脚本原文（三元组见 §5）。

---

## 4 本次两条意外发现（都会影响后续判据设计）

### 4.1 `which` 在本 exe 上**不能**作为可见性判据
C1 目录里明确存在 `fnA.m`，但 `which('fnA')` 返回 `'fnA' not found.`。⇒ `which` 的解析路径与调用解析路径**不同源**（至少对 loose 单文件如此）。
**结论：本单所有可见性判据一律不用 `which`/`exist`，只用「调用返回值 / 报错 identifier」。** 这条同时否掉了我原计划里「用 which 验证 local 不可见」的做法。

### 4.2 缺口范围比原假设**窄**：独立 session 裸调 local 时，改前**就**不可见
C4 的 6 个 local 名（来自清单 B：`bilinear_sub`/`sub_poly`/`inv_bilinear`/`fcdf_one`/`run_workload`/`tl_bench_loop`）在无关目录里 `which` 全 not found、`exist` 全 0。
⇒ 「`:1247` 无条件发布」只让 hidden 名在**同一次编译合成内**可见；**不**等于「任何会话里裸调 local 都能命中」。
⇒ 结论（**措辞限定·判据作废**）：**目前只证到：同一编译合成内可达（由调用判据证实，6/6 命中）；合成外可达性未验（原判据已作废，未重测）。** 在此之前不得引用本条。§11.1 的 503 机制（本文件 local 未能优先命中）与此一致。

---

## 5 未跑的格与理由（如实登记，不补猜）

| 格 | 状态 | 理由 |
|---|---|---|
| C5 三个合法跨文件调用 | **未跑** | `za12_body_bisect.m` / `za14_stack_which.m` 依赖 companion `ztry`，而 `docs\review\2026-12-08-solver-zeroarg\` 下**没有** `ztry.m`；直接跑会因 `ztry` 未定义得到假结论（正是 runtime-lead 提的「探针没走到被测点」）。需先补 companion 或另建 fixture，属新增测点，未获批次批准前不擅自扩 |
| C6 compare 现状存档 | **未跑** | 重跑 compare 需 `cargo run -p xtask -- compare`，在禁令范围内（可能触发编译）；只做**档案指向**：Leader 持有的 32 段报告（2930 passed / 10 failed / 153 warn）与锚点 `BB986306…79DE`，我不复跑、不复核 |
| C3b/C3c（其余两个 docs 调用方） | **未跑** | 与 C5 同因（缺 `ztry`）；`cell_m9` 之所以能跑，是因为它的 companion `cell_myprobe.m` 就在同目录 |

---

## 6 文件三元组（本报告生成后自算，见交付消息）

- `baseline_fname.ps1` 3,168 B / `651BFC943C2CBD18A1EF65034672F8F0D3732AA339D670B7E9200E83C9AEBCDE`
- `c1_a\fnA.m` 37 B / `8104CAC8C38DF2913A5CEC782ED9980A8B169F0C9EFB3DDACF83FD0ED903F90D`
- `c1_a\run_c1.m` 219 B / `A494D3E30BD09A9127A60CC4A4CD985055F229E4161A2B509436CD1DB17BE0E9`
- `c2_g5\fnA.m` 37 B / `8104CAC8C38DF2913A5CEC782ED9980A8B169F0C9EFB3DDACF83FD0ED903F90D`（与 C1 同内容同 sha，唯一变量是并存文件）
- `c2_g5\zb_dup.m` 37 B / `3F762C76FBFC4AC04517ACC2220BDA99E82F5C23522FE783CDF0E16CE025F3FF`
- `c2_g5\run_c2.m` 219 B / `0F750C817ED2D7A4E54EAF9283BD70CCC78900682950DD33E3C8BA5268F13289`
- `c4_localvis\run_c4.m` 470 B / `4594145616E3AE51D3795079BCFAE24BC4158BEFD7E80F06CD05B31ACECCB5A6`

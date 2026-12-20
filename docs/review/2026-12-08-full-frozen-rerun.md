# 权威口径单轮复跑报告（全量冻结）

> 单号：`TL-FULL-FROZEN-RERUN` · owner = platform-eng-lead
> 执行：2026-12-08 23:03:24.16 → 23:31:06.33（1,662 s ≈ 27 min 42 s）
> 定稿：2026-12-08 23:37（本文件三元素不入正文，见任务 `note` 与交付消息）

---

## 0. 范围声明（用户 2026-12-07 10:26 裁定，不扩大）

- **跑**：`toolbox/matlab` 范围全量用例 + 已有 shared 用例（`shared\controllib` 14 + `shared\optimlib` 2 = 16 函数）。
- **不跑**：`shared` 其余子目录（`spcuilib` / `mlreportgen` / `sldv` / `tracking` / `sigbldr` 等），留 V2.0。
- **分母不扩**：parity 分母保持 **458**；本轮实测函数数 **458**（`category/name` distinct），与分母吻合。
- `TL-ORDER-A-ROOTS` 已于 2026-12-07 completed ⇒ **顺序修复已纳入本轮**（本行只登记看板事实，未在本轮单独复验其数值）。
- 用例集、tol、runner 脚本 **全程未改动**（本轮无任何尺子/用例/断言编辑）。

---

## 1. 被测二进制：三件事分开写

**本轮主受测物 = 冻结副本，不是 `target\debug\` 活文件。**

### 1.1 副本存在（实测）

| 对象 | 路径 | bytes | mtime（保留原值） | sha256 |
|---|---|---:|---|---|
| tensorlab（本轮主受测物） | `target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe` | 180,750,848 | 2026-12-08 22:06:05.311 | `C6BAF9809B468271FF43868B8CEC6C66D0B9D068C38F516868F33F310CCDDAAD` |
| tl-mcp-server（冻结备用，**本轮未参与**） | `target\artifacts\tl-mcp-server-v2final-EEB97CF9-20261208-220607.exe` | 180,544,000 | 2026-12-08 22:06:07.631 | `EEB97CF958C5CA8C029B1DD644BE18F2DFC2FD3F43C6A84019609AD7F7D187BE` |

- 复制时校验：`SRC_MTIME_STABLE=True`（复制后源文件 mtime 未变）、`SHA_MATCH=True`（副本 == 源）。
- **复跑前/后复核**：跑前 23:06（Leader 独立）与跑后 23:36:15（本组复核）两次取到的副本 bytes/mtime/sha 与上表逐位一致 ⇒ **跑前跑后副本未被改动**。

### 1.2 sha 可核（口径）

- 上表 sha256 由**整文件字节**计算（`SHA256.Create().ComputeHash(File.ReadAllBytes)`），单位 B，非行数口径。
- 本轮 exe 是 V2 终版（含 `optimset.rs` 24,747 B / 21:15:10 的 B1 单前缀修复）。
- **Build #3 的 EXIT 属永久未取证**：本报告不写 exit=0，也不用 v4/no-op 追认。

### 1.3 台账缺行（**不得与本报告"存在且可核"混写**）

- `docs\testing\exe-ledger.md` 实测：**19,847 B / 119 行（口径 B）/ mtime `2026-12-07 21:56:06.894`**。
- 该表**最新 exe 行止于 `614F2B43…`（12-07 21:11:12）**，**12-08 的产物整批未追加**（含本轮 `C6BAF980…`，以及 `2A1078CE…`、`3EFAC5A2…`、`016B163E…`）。—— 行号级明细按 Leader 2026-12-08 23:30 口径转引，本组未重算该表的"最新行"。
- ⇒ 按该表**自身规则**「台账查不到 ⇒ 门禁判 INCONCLUSIVE」，**本轮主受测物在台账意义上自判 INCONCLUSIVE**。
- 三件事的分别表述（**必须分开引用，不得合并**）：
  1. **exe 存在**：副本在 `target\artifacts\`，180,750,848 B；
  2. **sha 可核**：`C6BAF980…`，跑前跑后一致；
  3. **台账缺行**：`docs\testing\exe-ledger.md` 无 12-08 行 ⇒ 该表意义上 INCONCLUSIVE。
- **本报告不写**「exe 已在台账 / 已固化可追溯」这类话。补行由 `TL-EXE-LEDGER-BACKFILL-20261208` 承担（纯追加、mtime 两种口径分列、不把台账自身 sha 写进台账）。
- `target\debug\` 那颗本轮**未取任何指纹**（构建窗口让给 app-ide 做 `TL-L8-DOUBLE-WRITE-FIX`）；**它现在已不是与本副本同一 sha**。

---

## 2. 执行环境快照

| 检查项 | 要求 | 实测 |
|---|---|---|
| `node.exe` 空表（跑前） | 必须无 | 22:55 探测 `ALL_CLEAR (no cargo/rustc/node)` |
| `node.exe` 空表（跑后，同一命令内） | 必须无 | 23:36 `node_count=0`；`MATLAB=0`、`tensorlab=0` |
| 单实例 | 遵守（runner 三个共享点：`target/toolbox-tests/tl/*.m`、`docs/testing/toolbox-report.md`、`target/toolbox-tests/results.json`） | 遵守：wrapper pid 31506 → **唯一 runner** `node` pid 9784（23:03:24 起）；无第二实例 |
| 跑前 `results.json` | bytes + mtime | 69,176 B / `2026-12-07 18:54:52.403` |
| 跑后 `results.json` | mtime 必须落在 启动→结束 窗口内 | 6,298,855 B / `2026-12-08 23:31:06.231` ✓（∈ 23:03:24→23:31:06） |
| 启动 / 结束时刻 | 绝对时间 | 23:03:24.16 / 23:31:06.33 |
| 驱动形态 | detached + `done.txt` 含 `EXIT=`（**前置重定向**，坑 46） | `.tmp\triage\rerun_v2final.cmd`，`>>"%D%" echo EXIT=%RC%` 前置写法，启动 23:03:23.891 |
| `EXIT=` 行自证 | 必须真的存在 | 存在（见下 §3.1） |
| MATLAB | R2026a | `MATLAB R2026a (3079 cases)`；另「跳过 56 个绘图用例（本机 MATLAB 图形栈不可用，仅 TensorLab 侧执行）」 |
| 外部并发 | app-ide 同时在 `target\debug` 构建 | 本轮 0 TIMEOUT、0 CRASH；最慢函数 `allmargin` 52.2 s / 预算 140 s，未见预算被挤爆 |

**执行命令（原样，无额外参数）**

```
node tests\toolbox_compare.mjs --tensorlab target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe
```

未加 `--category` / `--only-fn` / `--no-matlab` / `--timeout` / `--fn-timeout` ⇒ 全部默认：单用例 60 s（`--timeout`），整函数 `max(120 s, 20 s×用例数)`。

**时序**：23:03:24 起跑；23:27:22 `[458/458]` 函数级完成（TL 侧）；23:27:22–23:31:06 MATLAB 对比阶段（`batch 1/16 … 16/16`，共 3,079 例）；23:31:06 report 与 results.json 落盘。

---

## 3. 结果与桶核算

### 3.1 `done.txt` 五行原文

`.tmp\triage\rerun.done.txt` = **175 B / LF 5 / CR 5（CRLF）/ mtime 23:31:06.336 / sha `581FC570CC6FA2BF52C1A9D300961BC42DE7CF3D42ACB80E70743EBB42E0D21F`**

```
START=23:03:24.16
CMD=node tests\toolbox_compare.mjs --tensorlab target\artifacts\tensorlab-v2final-C6BAF980-20261208-220605.exe
PID_WRAPPER=31506
EXIT=1
END=23:31:06.33
```

（前三行由脚本起跑时写，`EXIT=`/`END=` 由收尾前置重定向追加 ⇒ 共五行。）

### 3.2 八桶表（逐条从 `results.json` 3,223 条重算，非抄报告）

| 桶 | 计数 |
|---|---:|
| PASS | 2912 |
| FAIL | 10 |
| WARN | 153 |
| KNOWN（机制级内核限制） | 40 |
| KNOWN-CASE（用例级已裁定差异） | 4 |
| SKIP | 104 |
| TIMEOUT | 0 |
| CRASH | 0 |
| **各桶之和** | **3223** |
| **分母（本轮用例数）** | **3223** |

**合计对账**

```
PASS 2912 + FAIL 10 + WARN 153 + KNOWN 40 + KNOWN-CASE 4 + SKIP 104 + TIMEOUT 0 + CRASH 0 = 3223 = 分母 3223 ✓
函数 distinct(category/name) = 458 = parity 分母 458 ✓
```

- 与 runner 自写报告 `docs/testing/toolbox-report.md` 的「桶核算式」逐项相同（该报告同句式：`PASS 2912 + FAIL 10 + … = 3223`）。
- **双人独立计数**：Leader 2026-12-08 23:35 用另一条代码路径独立数出同样六桶（PASS 2912 / WARN 153 / SKIP 104 / KNOWN 40 / KNOWN-CASE 4 / FAIL 10，合计 3,223）与函数 458 ⇒ 两类路径同值，**分母可作为结论使用**。
- 分类维度（32 分类）：`control` 220 例（4 FAIL）、`optimization` 74 例（2 FAIL）、`stats` 119 例（4 FAIL），其余 29 分类 0 FAIL。

### 3.3 `EXIT=1` 语义溯源（不是含糊的"有失败"）

- 直接读码：`tests\toolbox_compare.mjs:969`
  `process.exit(counts.FAIL > 0 || counts.CRASH > 0 ? 1 : 0);`
  ⇒ **`EXIT=1` 唯一含义 = `FAIL>0`（本轮 10）或 `CRASH>0`（本轮 0）**。
- 排除另两条退出路径：
  - `:155 process.exit(1)`（`abort()` 中断，会写 `FAILED …` 标记与 in-progress marker）——本轮未触发，report 与 `results.json` 均正常落盘；
  - `:967 process.exit(3)`（known 声明非法，fail-closed）——本轮未触发 ⇒ **known/KNOWN-CASE 声明全部合法**。
- 与超时无关：`CLI_TIMEOUT_EXIT = 124`（`:46`）未出现，TIMEOUT 桶 0、detail 含 `timeout|crash` 的 0 条。
- `EXIT=1` **不是**"跑不完"，也**不是**"崩溃"；1,662 s 内 458/458 函数与 3,079 例 MATLAB 对比全部完成。

---

## 4. 证据落盘（三元组；行数一律口径 B）

| 证据 | 路径 | bytes | 行/换行 | sha256 |
|---|---|---:|---|---|
| `results.json` 副本 | `docs/review/2026-12-08-full-frozen-rerun.results.json` | 6,298,855 | LF 294,696 / CR 0 | `583BA4D0C5EC2A3538C7B2D70BE626990360962395C8341C6C007AC04B7128E2` |
| （源）`results.json` | `target/toolbox-tests/results.json` | 6,298,855 | LF 294,696 / CR 0 | `583BA4D0…7128E2`（与副本同 bytes/同 mtime `23:31:06.231`/同 sha；Leader 23:35 独立核过） |
| runner 报告 | `docs/testing/toolbox-report.md` | 742,608 | LF 6,348 / CR 0 | `FDA5F617FB48940D283A9F50516497A127E3F19A709C097ECD5A175BF2E3C80D` |
| 逐函数 trace | `target/toolbox-tests/run-trace-functions-20261208-230325.json` | 60,009 | LF 3,665 / CR 0 | `2156A672AF26E1E3005522A0D310D53BA0617967C4C3E8B26CE8F9E772102F29` |
| 逐用例 trace | `target/toolbox-tests/run-trace-20261208-230325.jsonl` | 134,233 | LF 478 / CR 0 | `84F8E27DCF9FA196192A8791A22F7EC9A5E6B0BEB0D4199AC2C7CAAFF5F4D94E` |
| 运行日志 | `target/toolbox-tests/last-run-20261208-230325.log` | 1,201,176 | LF 77,372 / CR 33,148（**混合行尾**，非文档） | `78D31A10E1CDEF99845138896DAC2FD19C1C831B683E5E4F1C0ACDE0470422BA` |
| `done.txt` | `.tmp/triage/rerun.done.txt` | 175 | LF 5 / CR 5 | `581FC570CC6FA2BF52C1A9D300961BC42DE7CF3D42ACB80E70743EBB42E0D21F` |
| 驱动 stdout | `.tmp/triage/rerun.stdout.log` | 26,404 | LF 480 / CR 0 | `2E72E9C228AAD51DDC8626519F5D6756790F62104A712A06AD5C854EAD4C3862` |
| 驱动 stderr | `.tmp/triage/rerun.stderr.log` | 0 | LF 0 / CR 0 | `E3B0C44298FC1C149AFBF4C8996FB92427AE41E4649B934CA495991B7852B855`（空文件） |
| 用例生成目录 | `target/toolbox-tests/tl-20261208-230325/` | — | — | 459 个 `*.m`（`tl/*.m` 计数，含汇总脚本） |

- `docs/testing/toolbox-report.md` 是 runner 每次运行重写的活文件；上表是 **23:31:06.033 那次生成**的值。
- 旧报告在同一次启动时被移为 `target/toolbox-tests/toolbox-report.prev.md`（runner `:170-173` 的归档行为），**该 prev 是 12-07 18:54 的 10 函数子集运行（211 行，"用例 70"），不能当全量基线**。

---

## 5. 10 条 FAIL 明细（`tl.ok=True` + `ml.ok=True` ⇒ 全部是"算错了"）

| # | 用例 | 分类/函数 | kind | tol | 对比列 | 差异 |
|---|---|---|---|---|---:|---|
| 1 | `zp2ss-normal-1` | control/zp2ss | normal | 1e-8 | A2,B2,C2,D2 | A2 abs 3.551e+0 rel **7.101e-1**；C2 abs 5.918e-1 rel 5.918e-1 |
| 2 | `zp2ss-normal-2` | control/zp2ss | normal | 1e-8 | 同上 | A2 abs 5.858e-1 rel **1.953e-1**；C2 abs 5.858e-1 rel 4.142e-1 |
| 3 | `zp2ss-normal-3` | control/zp2ss | normal | 1e-8 | 同上 | A2 abs 8.536e+0 rel **1.219e+0**；C2 abs 7.113e+0 rel 1.778e+0 |
| 4 | `zp2ss-boundary-5` | control/zp2ss | boundary | 1e-8 | 同上 | A2 abs 1.200e+2 rel **1.091e+1**；B2 abs 1.000e+0 rel 1.0；C2 abs 1.096e+2 rel 1.827e+1 |
| 5 | `fmincon-boundary-5` | optimization/fmincon | boundary | 1e-4 | x,fval | **x abs 9.183e-4 rel 9.183e-4**（超 tol 约 9 倍） |
| 6 | `lsqlin-boundary-5` | optimization/lsqlin | boundary | 1e-6 | x,resnorm | **x abs 1.750e+0 rel 5.000e-1** |
| 7 | `glmfit-normal-1` | stats/glmfit | normal | 1e-6 | b,dev | **b abs 4.762e-1 rel 5.000e-1**（`dev` 未超） |
| 8 | `glmfit-normal-2` | stats/glmfit | normal | 1e-6 | b,dev | **b abs 8.611e+1 rel 5.639e-1** |
| 9 | `glmfit-normal-3` | stats/glmfit | normal | 1e-6 | b,dev | **b abs 1.244e-1 rel 2.685e-1** |
| 10 | `glmfit-boundary-5` | stats/glmfit | boundary | 1e-6 | b,dev | **b abs 1.043e+2 rel 5.406e-1** |

- 用例源码（`results.json.code` 原文）：
  1. `[A2,B2,C2,D2]=zp2ss(z,p,k);`　2. `[A2,B2,C2,D2]=zp2ss([],[-1;-2],2);`　3. `[A2,B2,C2,D2]=zp2ss([-1;-2],[-3;-4],1);`　4. `[A2,B2,C2,D2]=zp2ss([-1;-2;-3],[-4;-5;-6],1);`
  5. `fun=@(x) (x(1)-1)^2+(x(2)-2)^2; [x,fval,ef]=fmincon(fun,[0;0],[],[],[],[],[0;0],[1;1],[],[]);`
  6. `C=ones(6,2); d=(1:6)'; [x,resnorm,r,ef]=lsqlin(C,d,[],[],[],[],[],[],[],[]);`
  7. `X=[1 0;1 1;1 2;1 3;1 4;1 5]; y=[1 2 1 3 2 4]'; [b,dev]=glmfit(X,y,'normal');`
  8. `X=[1 0;1 1;1 2;1 3;1 4;1 5]; y=[0 0 1 1 1 1]'; [b,dev]=glmfit(X,y,'binomial');`
  9. `X=[1 0;1 1;1 2;1 3;1 4;1 5]; y=[1 1 2 3 5 8]'; [b,dev]=glmfit(X,y,'poisson');`
  10. `X=[1 0;1 1;1 2]; y=[0 0 1]'; [b,dev]=glmfit(X,y,'binomial');`
- **归因分级**：本报告只登记"双方均产出结果、数值超 tol"（**直接证据**）。**分诊归 `TL-RERUN-10FAIL-TRIAGE`（toolbox-lead）**——含独立复算与逐条定性；`fmincon-boundary-5` 只取证不改实现，空可行域那条 A/B 待用户裁。**本报告不对 10 条给出"实现错/用例错/参照错"的结论。**
- 未见任何一个 FAIL 用例出现 `exit 124`/崩溃特征。

---

## 6. 与 12-07 基线对照（**indicative，不是 decisive**）

- 基线来源：`target/toolbox-tests/toolbox-report.2026-12-07-baseline.md`（765,594 B / 6,308 行口径 B / 用例 **3,208** / PASS 2,728 / FAIL **2** / WARN 151 / KNOWN **275** / SKIP 52，**无 KNOWN-CASE 桶**）。
- **口径不同，因此不做对减**：分母 3,208 vs 3,223（用例集已变）、桶定义不同（基线无 KNOWN-CASE 桶，KNOWN 275 → 本轮 40）。**任何"新增 FAIL / 消失 FAIL"的差值都不成立。**
- 可写且已核的事实（**同 ID 在基线报告中的那一行**，直接读行，非推断）：本轮 10 条 FAIL 的同一 ID，在基线报告里**全部判为 KNOWN，理由是 RunMat 内核限制 K2**，原文均为 `error: Slicing only supported on tensors`。例：
  - `| \`zp2ss-normal-1\` | normal | \`[A2,B2,C2,D2]=zp2ss(z,p,k);\` | error: Slicing only supported on tensors | ok | **KNOWN** | RunMat 内核限制 K2：标量/张量切片限制 |`
  - `| \`glmfit-boundary-5\` | boundary | \`X=[1 0;1 1;1 2]; y=[0 0 1]'; [b,dev]=glmfit(X,y,'binomial');\` | error: Slicing only supported on tensors | ok | **KNOWN** | 同上 |`
- **限定措辞（必须原样保留）**：只能说「**同 ID 在 12-07 基线为 KNOWN · `error: Slicing only supported on tensors`**」。**不得**说成"同一用例同一口径前后对比"。据此只能作 **indicative** 提示：K2 修复后这些用例不再报内核限制、改为可算但数值不符，**属差异暴露**；**不判回归**。

---

## 7. WARN 桶口径疑点（**单列，本报告不解决**）

- WARN 153 的四象限（按 `tl.ok` / `ml.ok` 交叉）：

| 象限 | 计数 |
|---|---:|
| MATLAB 报错 + TensorLab 成功（`ml.ok=False, tl.ok=True`） | **44** |
| 双方都报错（`ml.ok=False, tl.ok=False`） | **0** |
| MATLAB 成功 + TensorLab 报错（`ml.ok=True, tl.ok=False`） | 32 |
| 双方都成功（`ml.ok=True, tl.ok=True`，数值/形态差异） | 66 |

- **疑点 1（Leader 点到、本组复核确认）**：`addpref` 的 normal-1/2/3 + boundary-4/5 **五条**均为 `tl.ok=True, ml.ok=False`，`detail` 原文形如「MATLAB 报错：`MATLAB:addpref:PreferenceAlreadyExists` 预设项 "a" 已存在于组 "tl_addpref_n1" 中。」——即 MATLAB 侧因**预设项跨批次残留**而报错，TensorLab 侧正常返回，最终记 **WARN**。（同函数 `abnormal-6/7` 是双方都报错 ⇒ PASS，符合语义。）
- **疑点 2**：文档里 WARN 的第一条分支是「MATLAB 与 TensorLab **均拒绝**该输入」，但本轮该分支实测 **0 例**；WARN 实际由「ML 报错/TL 成功」44 条 + 「TL 报错/ML 成功」32 条 + 「双方成功但有非数值差异」66 条构成。
- **归属**：这是 runner 判定顺序/分桶口径问题，已由 Leader 指派 toolbox 判「真差异 vs 尺子缺陷」。**本组不重复做、不改 runner、不改用例**，仅登记现象与计数。

---

## 8. 结论

**GO-WITH-RISK** —— 权威口径单轮复跑**完整跑完且分母自洽**（3,223 例八桶合计 = 分母，458/458 函数，双人独立计数一致，TIMEOUT 0 / CRASH 0），可证明"能跑完、能对齐到分母"；但 **FAIL 10** 尚待 `TL-RERUN-10FAIL-TRIAGE` 分诊（本报告不给实现层结论），**WARN 桶口径疑点**未决，且**主受测物在 `exe-ledger` 意义上仍是 INCONCLUSIVE（台账缺 12-08 行）**。

风险条目：

1. **台账缺行**：`docs\testing\exe-ledger.md` 无 12-08 行 ⇒ 按表自身规则本轮 exe 判 INCONCLUSIVE；补行任务 `TL-EXE-LEDGER-BACKFILL-20261208`（依赖本单）。影响：任何"exe 可追溯"的门禁结论在补行前不成立。
2. **10 条 FAIL 未定性**：`zp2ss`×4 / `glmfit`×4 / `fmincon`×1 / `lsqlin`×1；其中 `fmincon-boundary-5` 仅超 tol 约 9 倍（rel 9.18e-4 vs 1e-4），属"接近达标"而非量级错。影响：不能宣称"FAIL=0"。
3. **WARN 桶口径**：44 条为"ML 报错/TL 成功"却记 WARN（含 `addpref` 5 条），WARN 定义中"双方均拒绝"分支本轮 0 例。影响：WARN 153 这个数字目前**不可直接当"无缺陷"读**。
4. **基线不可对减**：分母 3,208 vs 3,223、桶定义不同 ⇒ 任何回归判定都缺决定性依据；本报告仅给 indicative 提示。

---

## 9. 自曝（过程瑕疵，独立成节）

1. **汇报消息一次被系统拒收**：首条结果汇报 2,070 字符 > 2,000 上限，被工具拒绝后压缩重发（未拆条绕过）。
2. **进度统计用错了量**：等待期间我用 `(?m)^CASE ` 数运行日志行数当进度（中途读到 2,088 → 2,396 → 2,866 → 4,823 → 6,302），**与真实用例数 3,223 不符**，一度以为分母不对。事后算术可解释：`3223（TL 侧 CASE 行）+ 3079（MATLAB 侧，等于 stdout 自打的 "MATLAB R2026a (3079 cases)"，且 3223 − SKIP 104 − KNOWN 40 = 3079）= 6302`，与日志实际值精确相等 ⇒ **日志两侧各写一遍 `CASE` 行**；但**我没有逐行分区验证**这一点，故仅作可解释、不作证据。**结论只以 `results.json` 的 3,223 条为准。**
3. **等跑期间一次读文件抛异常**：23:08 用 `[System.IO.File]::ReadAllLines(rerun.stdout.log)` 读正被 node 写入的日志，抛 IOException；此后改为 `Get-Item` 看 size/mtime、以及对需读内容显式用 `FileShare.ReadWrite` 打开，未再出现。
4. **`target\debug\` 未取任何指纹**：遵守构建窗口约束（只看存在性/mtime），因此本报告无法给出 `target\debug\tensorlab.exe` 的任何 sha；这**不是遗漏，是刻意不取**（它现在已不是副本那颗）。
5. **`toolbox-report.prev.md` 差点被当成基线**：该文件是 runner 启动时归档的"上一次报告"，而上一轮是 10 函数子集（70 例）。若按它对比会得到完全错的结论。改用 `toolbox-report.2026-12-07-baseline.md`，并在 §6 明确标注口径不同、不做对减。
6. **本文件自身三元素不在正文内**（坑 40 推论 (c)：活文件不记自身指纹）：定稿值见交付消息与任务 `note`。

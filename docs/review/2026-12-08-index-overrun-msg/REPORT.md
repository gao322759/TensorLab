# TL-L5-INDEX-OVERRUN-MSG 验收报告（标量越界读文案对齐）

- 单号：`TL-L5-INDEX-OVERRUN-MSG`
- 归属层：L5 错误文案语义域（实现位置在 `third_party/runmat/runmat-runtime/src/builtins/common/indexing.rs`，由 Leader 显式裁定按语义域归 runtime 执行，非越层）
- 执行者：runtime-lead
- 日期：2026-12-08
- 改前锚：`tensorlab-verbatim-016b163e-20261208-065504.exe` / `016B163ECC159932C4B66E5095B038C3C5513DCDAAF4E386D39564A7FED044FE` / 180,771,328 B
- 改后锚：`tensorlab-index-overrun-2a1078ce-20261208-195823.exe` / `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` / 180,771,328 B / 19:58:23

---

## 1. 裁定来源（写清前置，避免后人对口径）

按 Leader 2026-12-08 19:29 的四条裁定执行：

1. **文案语言：英文等价串**。理由（Leader 原话要点）：仓库既有口径是英文 MATLAB 文案（VM `indexing.rs:186-191` 已是此句）；TL 全仓错误文案英文，单点中文会破一致性；中文真值是**本机 locale 产物**（`DefaultCharacterSet=UTF-8` + 中文 locale），绑它等于绑机器。
2. **identifier 不动**，保持 `RunMat:SliceNonTensor`；与 MATLAB `MATLAB:badsubscript` 的差异**登记为缺口另立单**。
3. **归属按语义域**：错误文案是运行时错误语义，落点在 `runmat-runtime` builtins 只是实现位置；范围锁死 `:584-595` 与 `:596-608` 两个 `else`，**只改 msg 串**。
4. **尺子**：用户已批 A，platform 把 `kernelLimit()` 改成"旧串或新串都认"；本单**不得**动 `tests/toolbox_compare.mjs`。

**真值与 Leader 给定 B 措辞不符（须入档）**：Leader 19:16 给的 B 是 `Index exceeds the number of array elements` —— 既**缺第二句** `Index must not exceed 1.`，又**是英文**，而 R2026a 实测真值是中文。Leader 已于 19:29 自认"记我一次错"。本单按**真值补全英文等价串**落地，不照抄 B 的残句。

---

## 2. 真值来源（MATLAB R2026a，唯一期望来源）

- 版本回执：`@MATLAB_VER 26.1.0.3203278 (R2026a)`
- 入口：`D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe -batch "run('<driver.m>')"`（每格独立 .m，串行单实例；`bin\matlab.exe` 需提权，不可用）
- 采集方式：raw 重定向到 `.bin`，字节级落盘，非控制台转写
- 文件：`MATLAB_<case>.stdout.bin` / `MATLAB_<case>.stderr.bin`（本目录）

| case | 脚本 | MATLAB stderr 首行（UTF-8，原文） | stderr B | stderr sha256 |
|---|---|---|---|---|
| o1 | `x = 5;` + `x(2)` | `索引超过数组元素的数量。索引不能超过 1。` | 228 | `5B53AFCA2F1B2B22A93BDF79317ABFB977FF56E44BBD56FCF84D4D5684514D84` |
| o2 | `x = 5;` + `x(1,2)` | `位置 2 处的索引超出数组边界。索引不能超过 1。` | 239 | `7E4FBED6BBB4B1E34CB06B41D501FF4EC518C6C41085A027C1756A47FBC99F45` |
| o6 | `x = 5;` + `x(2,2)` | `位置 1 处的索引超出数组边界。索引不能超过 1。` | 239 | `0059264AD9CA530B95BC39073811052F7DA8D8B3D9721BB794E11D83BE14B164` |
| o3 | `x = 5;` + `x(0)` | `数组索引必须为正整数或逻辑值。` | 214 | `3B9B3BC93B8553C198414EE313031C30DDB8340E677AEE3F6A8718C78AA6C6BF` |
| o4 | `x = 5;` + `x(1,1)` | （无错误，exit 0） | — | stdout `2B2B6BFA8AD1435F8367FBA8E3D56BF45B408676F2162E0CD375049167A23C38` |
| o5 | `x = 5;` + `x(end)` | （无错误，exit 0） | — | stdout 同上 |
| c1 | `x=5; y=x(1)+10; fprintf('canary y=%d\n', y);` | （无错误，exit 0） | — | stdout 13 B `canary y=15` |

**中文真值的地位**：登记为"本机 locale 实测值"，作为将来"错误文案本地化"立项依据，**本单不落地**。MATLAB 侧 exit code 未采到（`Start-Process -PassThru` 取 `.ExitCode` 缺陷，见 §7），"≠0"由 stderr 非空推断。

---

## 3. 改动（只改 msg 串，两处）

文件：`third_party/runmat/runmat-runtime/src/builtins/common/indexing.rs`

| 项 | 改前 | 改后 |
|---|---|---|
| sha256 | `42B9CCCF4074AAE99827CBEA7971E36348574C3FF1B882110124CD4FA596B967` | `CCC9580365333ECEB4E91174274AA51B30FDC75F176C796575877B44C2520FCE` |
| bytes | 44,633 | 44,971 |
| 行数（口径 B：ReadAllLines） | 1132 | 1135 |
| mtime | 2026-12-08 03:26:50 | 2026-12-08 19:31:20 |

改动内容（+3 行是注释，无逻辑）：

- `:593`（`Value::Num(_) | Value::Int(_)` 分支的 `else`）
  `"Slicing only supported on tensors"` → `"Index exceeds the number of array elements. Index must not exceed 1."`
- `:607`（`Value::Bool(_) | Value::Complex(_, _)` 分支的 `else`）同上

**未改动，逐条列明**：

| 位置 | 内容 | 为何未动 |
|---|---|---|
| `:618` | CharArray 多下标仍 `"Slicing only supported on tensors"` | 不属标量数值族，超出本单范围 |
| `:639` | 前存 `"Index exceeds the number of array elements."`（**无第二句**） | 前存代码，本单未碰；与真值的"缺第二句"差异登记为缺口（§6-④） |
| `indexing.rs:27-33` | `is_scalar_identity_subscript` | 合法情形判定，零变化要求，未动 |
| VM `runmat-vm/.../dispatch/indexing.rs:186-191` | 已是同一英文文案 | 无需改，且本单不动 VM |
| `"Index out of bounds"` 全链 | — | 不在标量越界读族（`x(0)` 走另一路径），反向三格口径照办 |
| `tests/toolbox_compare.mjs` | 尺子 | 一字节未碰（Leader 明令） |
| `identifier` | `RunMat:SliceNonTensor` | Leader 裁定不动 |

---

## 4. 构建（两颗 exe，同源同批）

### 4.1 第一颗 `tensorlab.exe`

- 命令：`cargo build -p tl-cli`（`C:\Users\admin\.cargo\bin\cargo.exe`）
- 产物：`target\debug\tensorlab.exe`
  - bytes = **180,771,328**
  - mtime = **2026-12-08 19:58:23**
  - sha256 = **`2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F`**
- 冻结副本：`target\artifacts\tensorlab-index-overrun-2a1078ce-20261208-195823.exe`（bytes/sha 与上一致，已复核）
- 日志：`target\artifacts\build_index_overrun_20261208.log`（0 B，stdout 空）／`...log.err`（93 行）；`error[` **0**、`^error` **0**、`warning: … generated` **3**（deprecated API 类，无一涉及本改动）；尾行 `Finished dev profile [unoptimized + debuginfo] target(s) in 24m 10s`

### 4.2 第二颗 `tl-mcp-server.exe`

- 命令：`cargo build -p tl-mcp-server`
- 产物：`target\debug\tl-mcp-server.exe`
  - bytes = **180,564,480**
  - mtime = **2026-12-08 20:02:14.409**
  - sha256 = **`4338FF183F98D864683BBC76F0543F8D5FC4752E58735071397428CB7A2A1040`**
- 冻结副本：`target\artifacts\tl-mcp-server-index-overrun-4338ff18-20261208-200214.exe`
- 日志：`target\artifacts\build_index_overrun_mcp_20261208.log`（0 B）／`...log.err`（81 行）；`error[` **0**、`^error` **0**；尾行 `Finished dev profile [unoptimized + debuginfo] target(s) in 2m 41s`
- 旧值（仅比对用，已被覆盖）：180,564,480 B / 06:47:37 / `07EE9D76…B71FE93`；保留副本 `target\artifacts\tl-mcp-verbatim-07ee9d76-20261208-065504.exe`

### 4.3 同源同批的证明（可复核）

1. `indexing.rs` 本次改动后 mtime **19:31:20**，两颗 exe 的构建时刻（19:34 起 / 20:00 起）都晚于它，期间该文件未再被写（sha 恒为 `CCC95803…C2520FCE`）。
2. 第二颗构建日志的 `Compiling` 行**只有** `tl-mcp-server v0.7.0` 一条 —— 没有重编 `runmat-runtime`/`runmat-vm`，说明它复用了第一颗构建产出的同一份 runtime rlib（`target\debug\deps\librunmat_runtime-e185bad2ea192022.rlib` / 1,373,214,300 B / 19:54:13 / `CF5D39C40D57CC4D524593E1170CA52C4F47AFEDFDD830F43F843B346773750E`）。
3. 行为面双出口实测同句（§5.3），两出口都不是旧串。

结论写法：**两颗 exe 由同一次文案改动、同一源码状态产出，无夹带其他改动**（判据：同一 `indexing.rs` sha + 第二颗未重编 runtime + 双出口各自实测到新串）。

---

## 5. 验证

### 5.1 v1 判决（原始，未修改，保留为记录）

脚本 `verify_index_overrun.ps1` + `index_overrun_expectations.tsv`，tag `20261208_1958`：

`PASS=2  FAIL-BYTES=5  FAIL=0  FAIL-NO-CHANGE=0  FAIL-EXIT=0  total=7`（exit 1）
逐格 tsv：`index_overrun_verdict_20261208_1958.tsv`

### 5.2 v1 判据的两处缺陷（实测证伪，非实现缺陷）

**(R1) o2/o6 被判成 `unchanged` 是错的。** v1 假设 `x(1,2)` 与 `x(2)` 走不同代码路径。实测：`Value::Num|Int` 与 `Value::Bool|Complex` 两个 `else` **同时服务 1 下标与多下标标量读**，所以改这两处必使 o2/o6 一起变。这属于 Leader 的"范围锁死两个 else"的必然结果，不是越界改动。定性：**老串同样错 ⇒ 不是回归**；改后仍 ≠ 真值 ⇒ 登记缺口（第二单）。

**(R2) `unchanged` 用逐字节比 stderr 不可达。** TL 每次运行都往 stderr 写 wall-clock `[VM <n> ms]`。证据（同一颗 exe `2A1078CE` 连跑两次）：

```
o4_scalar_x11  run1 err=5B564D2032342E30206D735D0A  run2 err=5B564D2032352E30206D735D0A  identical=False
c1_canary_legal run1 err=5B564D2032372E30206D735D0A  run2 err=5B564D2033362E30206D735D0A  identical=False
```

即 `[VM 24.0 ms]` vs `[VM 25.0 ms]`、`[VM 27.0 ms]` vs `[VM 36.0 ms]`。**逐字节规则连"同一颗 exe 自己跟自己"都过不了**，用它判 FAIL 是把噪声当回归。

另有分析脚本自身一个 bug（已修，记录在案）：PowerShell 会把单元素 `List[string]` 拆成裸 `String`，导致 1 行流被当成字符串比较（`differing=0` 的假相等）。修法 `return ,$res.ToArray()`，修复后 `index_overrun_diff_analysis_v2_20261208_1958.tsv` 才得到正确逐行差异。

### 5.3 v2 判决（判据修订已披露，非静默改判）

判据修订写在 `index_overrun_expectations_v2.tsv` 头部（R1/R2 全文），v1 文件原样保留。v2 仅做两件事：①o2/o6 改判为 `changed_scalar_msg`（要求新串存在、旧串消失、exit 不变，且**必须仍然不含 MATLAB 真值**——含了判 `FAIL-TRUTH-PRESENT`）；②`unchanged` 行比较前把匹配 `^\[VM [0-9.]+ ms\]\r?\n$` 的行掩码为 `<TIMING>`，**此外不掩任何字节**。

脚本 `verify_index_overrun_v2.ps1`，tag `20261208_2015_v2`，exit 0：

`PASS=5  CHANGED-MSG-REGISTERED-GAP=2  FAIL=0  FAIL-EXIT=0  FAIL-BYTES=0  FAIL-TRUTH-PRESENT=0  FAIL-NO-CHANGE=0  total=7`
逐格 tsv：`index_overrun_verdict_v2_20261208_2015_v2.tsv`

逐格原文（改前 `016B163E` / 改后 `2A1078CE`）：

| case | 改前 exit | 改后 exit | 改后 stderr 原文（`<LF>` 标记，含 `[VM]` 行） | 判决 |
|---|---|---|---|---|
| o1 `x(2)` | 1 | 1 | `Error (line 2): Index exceeds the number of array elements. Index must not exceed 1.<LF>[VM 29.0 ms]<LF>Error (line 2): Index exceeds the number of array elements. Index must not exceed 1.<LF>` | PASS |
| o2 `x(1,2)` | 1 | 1 | 同上（新串） | CHANGED-MSG-REGISTERED-GAP |
| o6 `x(2,2)` | 1 | 1 | 同上（新串） | CHANGED-MSG-REGISTERED-GAP |
| o3 `x(0)` | 1 | 1 | `Error (line 2): Index out of bounds<LF>[VM 23.0 ms]<LF>Error (line 2): Index out of bounds<LF>` | PASS（除 time 行逐字节相同） |
| o4 `x(1,1)` | 0 | 0 | `[VM 22.0 ms]<LF>`；stdout `ans = 5<LF>` | PASS |
| o5 `x(end)` | 0 | 0 | `[VM 21.0 ms]<LF>`；stdout `ans = 5<LF>` | PASS |
| c1 canary | 0 | 0 | `[VM 28.0 ms]<LF>`；stdout `canary y=15<LF>` | PASS |

改前 o1/o2/o6 的 stderr 原文：`Error (line 2): Slicing only supported on tensors<LF>[VM … ms]<LF>Error (line 2): Slicing only supported on tensors<LF>`（三格同一句）。

### 5.4 MCP 双出口取证（两出口都换上了新串）

同一格 `o1_scalar_x2.m`（cwd = 仓库根），MCP 走 NDJSON JSON-RPC（`initialize` → `tools/list` → `tools/call name=run`），raw 字节落盘：

| 出口 | exe sha256 | 该格导出串（原文） | 文件 |
|---|---|---|---|
| CLI | `2A1078CE…E9B61F` | `Error (line 2): Index exceeds the number of array elements. Index must not exceed 1.` | `TL_20261208_1958_after_o1_scalar_x2.stderr.bin` |
| MCP（新） | `4338FF18…2A1040` | `{"id":3,…"result":[{"text":"ERROR: Index exceeds the number of array elements. Index must not exceed 1.\n","type":"text"}]}` | `MCP_new4338ff18_o1_scalar_x2.stdout.bin` / sha `A349830382A000C7A8E222A9A944C68628216D3D961F69BA434ED9CF29CCA6AB` / 1024 B |
| MCP（旧，对照） | `07EE9D76…B71FE93` | `{"id":3,…"result":[{"text":"ERROR: Slicing only supported on tensors\n","type":"text"}]}` | `MCP_old07ee9d76_o1_scalar_x2.stdout.bin` / sha `63A6977DB8F321E5A6DBFC7E751FEE056771C75DF104474C1B605C78B434FD62` / 989 B |

两出口 exit 均为 0（MCP 把错误包成 `type=text` 内容，不设非零退出），stderr 均为 0 B。MCP 侧"改前/改后"双向可比，因为旧 MCP 有保留副本 `tl-mcp-verbatim-07ee9d76-…exe`。

---

## 6. 登记缺口（本单只登记，不修）

| # | 缺口 | 证据 | 处理 |
|---|---|---|---|
| ① | o2 `x(1,2)`、o6 `x(2,2)` 真值是**带位置的**（`位置 2 处的…` / `位置 1 处的…`），TL 只有通用句 | §2 表 vs §5.3 | 第二单，需按下标个数/位置分支 |
| ② | o3 `x(0)` 真值 `数组索引必须为正整数或逻辑值。`，TL 仍是 `Index out of bounds` | `TLv2_20261208_2015_v2_after_o3_scalar_x0.stderr.bin` | 第二单，属"零/负索引"族，本次未碰 |
| ③ | identifier：MATLAB `MATLAB:badsubscript` vs TL `RunMat:SliceNonTensor` | 源码 `:593`/`:607` id 参数 | Leader 裁定不动；另立单 |
| ④ | 前存 `:639` `Index exceeds the number of array elements.`（**缺第二句**） | 源码检索 | 既存代码，本单未碰；与真值差异登记 |
| ⑤ | 标量法文案全部为英文，MATLAB 本机为中文（locale 产物） | §2 | 登记为"错误文案本地化"立项依据，不落地 |

---

## 7. 影响面与已知遗留

- **K2 桶计数风险：已于 2026-12-08 20:13 解除（Leader 复核）**。`tests\toolbox_compare.mjs` 现值 = 52,060 B / mtime 19:33:10.271 / `4CCCD0EAB7C4B4F4D7B8C79F1CE84908C1CCF2F3A1E725AB68B93B015D8B8F35`，`kernelLimit()` 位于 **L665-672**：`:671` 旧串 `startsWith("Slicing only supported on tensors")` **||** `:672` 新串 `startsWith("Index exceeds the number of array elements. Index must not exceed 1.")` —— 用户批的 A 方案已落地，旧串或新串都认。**因此 K2 桶结论可以引用本 exe**（本单仍未动该文件一字节；A 方案由 platform 实施）。
- **同串依赖的测试断言**（均在别的域、本单未动）：`crates\tl-commands\tests\adversarial.rs:176-180`（`Index out of bounds`）、`tl-kernel\tests\kernel_canaries.rs:660`、`k2_scalar_colon.rs:184`。本单不改它们；若因新串失配，属这些单的域。
- `k2_scalar_colon.rs:156-158` 注释仍写 `x(2) → Slicing only supported on tensors`，与实现已不同步（未改，仅记录）。
- **bytes 相同的陷阱**：改前 `016B163E` 与改后 `2A1078CE` 的 `tensorlab.exe` **均为 180,771,328 B**；`tl-mcp-server.exe` 新旧**均为 180,564,480 B**。"变了没"只能用 sha256 或实跑判定，禁止用字节数。
- **未验证项**（不得写成已通过）：MATLAB 侧 exit code（`Start-Process -PassThru` 取 `.ExitCode` 为空，脚本未改 PSI 方式，MATLAB exit ≠0 目前由 stderr 非空推断）；`-2i` 12 格本轮按令未跑。

---

## 8. 结论

**GO-WITH-RISK** —— 目标格 o1 已按真值（英文等价串）对齐、合法情形零变化（o3/o4/o5/c1 掩码后逐字节相同）、两出口均实测到新串、双构建 0 error；风险在"必须由 platform 先落地 K2 判据 A 方案，否则 K2 桶计数会翻"，以及 o2/o6/o3 与真值的分叉仍存（已登记，第二单）。

### 本目录产物清单（全部带 tag，未覆盖任何历史文件）

| 文件 | 说明 |
|---|---|
| `o1_scalar_x2.m` … `c1_canary_legal.m` | 7 个用例脚本 |
| `MATLAB_<case>.std{out,err}.bin` | R2026a 真值原始字节 |
| `run_matlab_cases.ps1` | MATLAB 逐格采集（exit code 采不到，已知缺陷） |
| `capture_tl_cases.ps1` | TL 字节级采集（PSI 方式，exit code 可靠） |
| `capture_mcp_case.ps1` | MCP NDJSON 驱动采集（stdin 走 raw UTF-8 字节） |
| `TL_before_016b163e_*` / `tl_index_overrun_before_016b163e.tsv` | 改动前 TL 行为存档 |
| `index_overrun_expectations.tsv` | v1 期望（原样保留） |
| `verify_index_overrun.ps1` / `index_overrun_verdict_20261208_1958.tsv` | v1 判决及原始 tsv |
| `index_overrun_expectations_v2.tsv` | v2 期望（头部含判据修订 R1/R2 全文） |
| `verify_index_overrun_v2.ps1` / `index_overrun_verdict_v2_20261208_2015_v2.tsv` | v2 判决 |
| `analyze_index_overrun_diff.ps1` / `index_overrun_diff_analysis_v2_20261208_1958.tsv` | 逐行差异分析（修 bug 后版本） |
| `TL_20261208_1958_{before,after}_<case>.std{out,err}.bin` | v1 双跑原始字节 |
| `TLv2_20261208_2015_v2_{before,after}_<case>.std{out,err}.bin` | v2 双跑原始字节 |
| `MCP_{new4338ff18,old07ee9d76}_o1_scalar_x2.std{out,err}.bin` | MCP 双出口原始字节 |

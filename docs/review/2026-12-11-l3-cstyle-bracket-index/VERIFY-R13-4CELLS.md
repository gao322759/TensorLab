# cstyle 4 格窗后验证（r13 新锚）

> 采集：2026-12-11 09:41:32–09:44:20（+08:00）。执行：runtime-lead。卡：`TL-L3-CSTYLE-BRACKET-INDEX`。
> 本文件是**行为证据**，不改任何 `.rs`、不改尺子、不动 `target`。

## 0. 结论先行

> **必须随本报告一起引用的限定语（Leader 09:45 定格，不得省略）**：c1 `{1[2]}` 期望「解析期 Syntax error」是 **TL 自己的设计决定，不是 R2026a 真值**。**在拿到 MATLAB 真值之前，这 4 格只能证明「新代码没有退回旧的运行时错」，不能证明「与 MATLAB 一致」。** 任何引用本报告的地方都须带这句限定词。

- **4 格 4 PASS**（`SELFTEST=PASS cells=4 failures=0`，脚本 exit=0），锚 = r13 新 exe。
- **判别力同场对照**：同一脚本在旧锚 r11 上 **3 FAIL / 1 PASS**（script exit=1）⇒ 门不是恒真，能分辨新旧行为。
- **不需要 `cargo`**：本节全部用现成 `tensorlab.exe run <file>.m` 跑，未执行 `cargo test`/`cargo build`，未与新窗抢锁。
- **性质**：这是**抽检通过**，**不是验收通过**；卡 `TL-L3-CSTYLE-BRACKET-INDEX` **保持 pending，不结**。

## 1. 被测锚（本人自算，非采信）

| 项 | 值 |
|---|---|
| 路径 | `F:\软件开发\TensorLab\target\debug\tensorlab.exe` |
| bytes | **180,838,400** |
| sha256 | **`dc623d4cf064d9769260ca51eb033f1c5db7161d95c5b01d9b807ba74b8d4da1`** |
| mtime | **2026-12-11 09:38:05.003** |
| 采于 | 2026-12-11 09:41:32.136 |

对照旧锚：`F:\软件开发\TensorLab\docs\review\2026-12-08-imag-juxt-truth\exe-frozen\tensorlab-DC88B52C.exe`（r11，180,822,528 B / `dc88b52c…`）。
被验证的改动：`F:\软件开发\TensorLab\third_party\runmat\runmat-parser\src\parser\expr.rs`（32,429 B / `6ae379de441997a979ad10d4b3fceb5658306e2ebef3f2c09a33d24fd1c03657` / 行 225-239）——本节只验行为，不重复验代码指纹。

## 2. 门（未改一行）

- 脚本：`F:\软件开发\TensorLab\docs\review\2026-12-11-l3-cstyle-bracket-index\probes\SELFTEST-CSTYLE-BEHAVIOR.ps1`（ASCII-only，`-Exe` / `-Scratch` / `-TimeoutMs`）。
- 命令（真实）：`powershell -NoProfile -ExecutionPolicy Bypass -File <脚本> -Exe "F:\软件开发\TensorLab\target\debug\tensorlab.exe"`（默认 scratch `F:\tl_tmp\cstyle-behavior`；旧锚对照用 `-Scratch F:\tl_tmp\cstyle-behavior-old`）。
- 单格真实命令形态：`"F:\软件开发\TensorLab\target\debug\tensorlab.exe" run "<scratch>\<cell>.m" -TimeoutMs 90000`。
- 判据（脚本原句，逐字）：
  1. `c1 {1[2]} must be REJECTED at parse time (exit!=0, no ERRID)`
  2. `c2 {1 [2]} must BE LEGAL 1x2 cell (old exe wrongly rejects it: TL_TOO_STRICT)`
  3. `c3 x[2] must be REJECTED at parse time (exit!=0, no ERRID)`
  4. `c4 positive control: a runtime error MUST still print ERRID (probe alive)`

## 3. 四格逐格证据（r13 新锚）

### c1 `{1[2]}` 解析期拒绝 — PASS
- `.m`（94 B / `720eccff73bf37243811d889aaa88d7817081a59c849dc25c8a1dc2e7cecc942`）：
```
try
  y = {1[2]};
  disp(y);
catch e
  fprintf('ERRID=%s\n', e.identifier);
  rethrow(e);
end
```
- stdout 原文：**（空）**
- stderr 原文：
```
Error: Syntax error at position 0: C-style bracket index is not valid MATLAB syntax; use parentheses
[VM 115.0 ms]
```
- exit：**1**；判据：`exit!=0` 且无 `ERRID=` ⇒ 通过。拒绝发生在**解析期**（stderr 是 `Error: Syntax error`，不是 `Error (line N):` 的运行时错误）。

### c2 `{1 [2]}` 合法 1×2 cell — PASS
- `.m`（119 B / `c9e010ce21de69b879127e67ef69fb53400eb118ceab28d59188372ae782bd1b`）：
```
try
  y = {1 [2]};
  fprintf('NUMEL=%d\n', numel(y));
catch e
  fprintf('ERRID=%s\n', e.identifier);
  rethrow(e);
end
```
- stdout 原文：`NUMEL=2`
- stderr 原文：`[VM 3711.0 ms]`
- exit：**0**；判据：`exit==0` 且无 `ERRID=` 且命中 `NUMEL=2` ⇒ 通过（空白分隔的 `[` 起新元素，仍合法）。

### c3 `x[2]` 解析期拒绝 — PASS
- `.m`（105 B / `44cfef05fce3d35b6deb0b24aaabe43ea7fa72660333a63e1a74f90705596115`）：
```
try
  x = [1 2];
  y = x[2];
  disp(y);
catch e
  fprintf('ERRID=%s\n', e.identifier);
  rethrow(e);
end
```
- stdout 原文：**（空）**
- stderr 原文：
```
Error: Syntax error at position 0: C-style bracket index is not valid MATLAB syntax; use parentheses
[VM 2.9 ms]
```
- exit：**1**。注：旧锚此格是 `exit=0`、stdout `2`（被当合法索引），故这格是「从对变错」方向的**能力新增**，不是回退。

### c4 阳性对照：运行时错误仍打印 ERRID — PASS
- `.m`（109 B / `c8076391d3de2e7f2a6f79e3f1154cca970809dcfe284db194eac5c874ed2c7b`）：
```
try
  x = [1 2];
  y = x(false);
  disp(y);
catch e
  fprintf('ERRID=%s\n', e.identifier);
  rethrow(e);
end
```
- stdout 原文：`ERRID=RunMat:UnsupportedIndexType`
- stderr 原文：
```
Error (line 7): Unsupported index type: expected numeric scalar, got Bool(false)
[VM 648.0 ms]
```
- exit：**1**；判据：`ERRID` 命中 ⇒ 探针活着（`CTRL_HITS=1`）。此格的作用是防「try/catch 与 ERRID 打印整体失效导致前 3 格假 PASS」。

脚本汇总原文：
```
PASS  c1 ... / PASS  c2 ... / PASS  c3 ... / PASS  c4 ...
----
EXE=F:\软件开发\TensorLab\target\debug\tensorlab.exe
CTRL_HITS=1
SELFTEST=PASS  cells=4  failures=0
```
script exit = **0**。

## 4. 判别力对照（旧锚 r11 `DC88B52C`，同脚本同 4 格）

```
FAIL  c1 ... exit=1 errid=True out=[ERRID=RunMat:SliceNonTensor]
FAIL  c2 ... exit=1 errid=True out=[ERRID=RunMat:SliceNonTensor]
FAIL  c3 ... exit=0 errid=False out=[2]
PASS  c4 positive control: a runtime error MUST still print ERRID (probe alive)
----
CTRL_HITS=1
SELFTEST=FAIL  cells=4  failures=3
```
script exit = **1**。

- 旧锚上 c1/c2 都走**运行时** `RunMat:SliceNonTensor`（说明旧解析器把 `{1[2]}`、`{1 [2]}` 都收下，到运行期才炸，且 `{1 [2]}` 本应合法）；
- 旧锚上 c3 `x[2]` **被当合法**（`exit=0` 输出 `2`）；
- ⇒ 同一把尺在新旧锚上结果不同，门具备鉴别力；**且两次跑旧锚结果逐格相同**（09:44:20 本次 vs 06:5x 首次）——这是同一 exe 的可重复性，按 R28 只记 **n=1**，不当成两个观测点。

## 5. 覆盖了什么 / 没覆盖什么

**覆盖（4 格）**
1. cell 字面量内**紧邻** `[`：`{1[2]}` ⇒ 解析期拒绝（新行为）。
2. cell 字面量内**空白分隔** `[`：`{1 [2]}` ⇒ 合法 1×2 cell（防止把修复做成过严，TL_TOO_STRICT 反向）。
3. 普通变量**紧邻** C 式下标：`x[2]` ⇒ 解析期拒绝（主判据的「真身」路径）。
4. 探针自证：运行时错误路径仍能打印 `ERRID`（防假 PASS）。

**未覆盖（本次没跑，不能算通过）**
- 多行 cell 字面量（元素跨行）、跨行续行 `...` 内的 `[`；
- 嵌套：`{a{1}[2]}`、`{1 {2}[3]}`、`{1[2][3]}`；
- `[` 紧跟 `}`：`{[2]}`、`{1[2}`（不配平）等畸形输入的真实报错形态；
- 换行/逗号分隔元素与 `[` 的交互（`{1,\n[2]}`）；
- 与 MATLAB R2026a 的**逐条对拍**：本节只验 TensorLab 自身前后行为变化，**没有**对新行为做 MATLAB 真值比对（若需，另取 `D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe` 真值）；
- 主集 13 格 + `c01–c03` + `p01/p02` + K85 18 格 IMAG + guard 4 格三方回归（r10 `E223E4F4` / r11 `DC88B52C` / r13 新锚）——**本节未跑**，卡未结。

## 6. 风险与阻塞

- `runmat-core` 构建期 2 条 warning（含 `primary_function_names` overwritten-before-read）属本层，**已按 Leader 指示不动**，等原文抄全后再定是否单开。
- 卡 `TL-L3-CSTYLE-BRACKET-INDEX` 仍 `pending`：本成员当前已有一个 `in_progress`（`TL-L5-FIELD-ASSIGN-AUTOCREATE-R2`），受「同一时刻只能一个进行中」约束无法认领；结单方式（改派 / 临时降级 / 直接以本报告结单）请 Leader 指示。
- 余下未覆盖项与三方回归需另起一次运行（不占构建窗），按指示排。

## 7. 结论

**GO（限 4 格范围）**：r13 新锚（`dc623d4c…4b8d4da1`）上 4 格 4 PASS，同场旧锚 3 FAIL 证明门有鉴别力；未覆盖项如 §5 所列，主集与三方回归未做，卡不结。
**限定语照 §0**：只证明「没退回旧运行时错」，不证明「与 MATLAB 一致」。

## 8. 结单判据与排期（Leader 09:45 定，不猜）

卡 `TL-L3-CSTYLE-BRACKET-INDEX` **保持 pending、不由本成员认领**（同一时刻只一个 `in_progress`，当前是 `TL-L5-FIELD-ASSIGN-AUTOCREATE-R2`，**不 pause**）。

允许提交结单申请的必要条件（缺一不结）：
1. **主集 13 格 + `c01–c03` + `p01/p02` + K85 18 格 IMAG + guard 4 格三方回归**（r10 `E223E4F4` / r11 `DC88B52C` / r13 新锚）全部跑完；
2. **MATLAB R2026a 真值对拍 ≥2 格**，命令用 `D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe -batch`（**不是** `bin\matlab.exe`）；其中必须包含 `{1 [2]}` 与 `{1[2]}` 在 MATLAB 里是否同结果这一问；
3. 提交时贴：脚本 exit、`SELFTEST` 汇总行原文、**旧锚同场对照逐格结果**。

**排期约束**：`F:\d-offload\Win10_LTSC_My.GHO` 16,537,357,280 B 刚写入磁盘、platform 正在算拷贝侧 sha（16.5 GB 读 F:）；主集与三方回归都要读 F: 上的 exe，**现在不开跑，等 Leader 发话**；首跑与重跑两组都要保留。
`runmat-core` 2 条 warning：**不动**，等原文抄全再定是否单开。

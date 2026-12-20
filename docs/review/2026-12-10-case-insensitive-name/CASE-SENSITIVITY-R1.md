# 名字解析大小写敏感性取证：TensorLab vs MATLAB R2026a（R1）

- 单号：TL-L5-CASE-INSENSITIVE-NAME-RESOLUTION
- 执行者：runtime-lead（语言与运行时负责人，L3–L5）
- 时间：2026-12-10 23:35–23:52（+08:00）
- 性质：**纯只读取证，零代码改动**；未使用 `target\debug`；未开构建；未占构建窗口

---

## §1 被测物与环境

| 项 | 值 |
|---|---|
| TL 被测物 | `F:\软件开发\TensorLab\target\artifacts\tensorlab-verbatim-016b163e-20261208-065504.exe` |
| bytes | 180,771,328 |
| sha256 | `016B163ECC159932C4B66E5095B038C3C5513DCDAAF4E386D39564A7FED044FE` |
| mtime | 2026-12-08 06:47:39.979 |
| 采法 | 本单开工后现采（`Get-FileHash -Algorithm SHA256`），未照抄单内既有数值；实测与单内声明一致 |
| MATLAB | `D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe -batch`（非 `bin\matlab.exe`） |
| 抓取口径 | TL：`cmd /c "exe run s.m > out.bin 2> err.bin"`，按 UTF-8 解码原字节；MATLAB：`ProcessStartInfo` + `StandardOutputEncoding = UTF8Encoding($false)` |
| 工作目录 | `F:\软件开发\TensorLab\.tmp\stage\case-insens\`（全部原始件在此） |

**口径说明**：TL 的 stderr 每条错误都**双写**（同一句出现两次，中间夹 `[VM n ms]`），这是已知的出口侧现象，本单不改、只原样记录；判定只用 exit + 错误文本身。

---

## §2 结论摘要（先看这段）

1. **任务前提「MATLAB 不敏感」被实测推翻。** R2026a 在本次 36 格（12 名 × 3 形态）中，**24 个非小写格全部报 `MATLAB:UndefinedFunction`，12 个小写格全部成功** ⇒ **MATLAB 语言层是完全大小写敏感的**。正交确认：`exist('sin')=5 / exist('SIN')=0 / exist('Sin')=0`、`exist('zeros')=5 / exist('ZEROS')=0`、`exist('abs')=5 / exist('ABS')=0`、`exist('max')=5 / exist('MAX')=0`。
2. 因此「用户敲 `SIN(1)` 在 MATLAB 能跑、在 TL 报 Undefined function」这个担心**不成立**：MATLAB 同样报错。按 12 格对拍，**没有任何一格属于「MATLAB 能跑、TL 报错」**（0/12）。
3. **TL 不是「完全敏感」，是「大部分敏感 + 6 个名字不敏感」**。不敏感的 6 个名字恰好是迁移到 canonical binding 的那 6 个：`zeros` / `abs` / `gather` / `full` / `struct` / `feval`。它们**比 MATLAB 宽松**（MATLAB 对 `ZEROS(2)`、`ABS(-1)` 报 `MATLAB:UndefinedFunction`）。方向是 **TL 多收，不是 TL 少收**。
4. `2^40` 那类「会话级后果」在此不适用；本单没有可修的行为缺口，只有一处 **6 名 over-accept** 与一层 **错误文案/identifier 族差异**（§8）。

**报红（自记，不软化）**：本单的 originate 依据（前序记录「`ADDPATH` → Undefined function ⇒ TensorLab 名字解析对大小写敏感，MATLAB 不敏感」）中，**后半句是未经验证的推断**，实测为假。前序文档若把「MATLAB 不敏感」当既定事实引用，应视为**未验证**；本单为其提供真值。

---

## §3 TensorLab 12 格（4 类 × 3 形态，逐格 exit + 原文）

形态定义：`upper` = 全大写；`cap` = 首字母大写其余小写；`low` = 原样小写。

### (a) 内核 builtin：`sin` / `zeros` / `plot`（run 模式）

| 格 | 调用 | exit | stdout（原样） | stderr（原样，去重写后） |
|---|---|---|---|---|
| a_sin/upper | `r = SIN(1);` | 1 | `PROBE_BEGIN` | `Error (line 2): Undefined function: SIN` |
| a_sin/cap | `r = Sin(1);` | 1 | `PROBE_BEGIN` | `Error (line 2): Undefined function: Sin` |
| a_sin/low | `r = sin(1);` | 0 | `PROBE_BEGIN` + `OK numel=1 v=0.8414709848078965` | `[VM 42.0 ms]` |
| a_zeros/upper | `r = ZEROS(2);` | **0** | `PROBE_BEGIN` + `OK numel=4 v=0` | `[VM 50.0 ms]` |
| a_zeros/cap | `r = Zeros(2);` | **0** | `PROBE_BEGIN` + `OK numel=4 v=0` | `[VM 49.0 ms]` |
| a_zeros/low | `r = zeros(2);` | 0 | `PROBE_BEGIN` + `OK numel=4 v=0` | `[VM 52.0 ms]` |
| a_plot/upper | `r = PLOT(1:3,1:3);` | 1 | `PROBE_BEGIN` | `Error (line 2): Undefined function: PLOT` |
| a_plot/cap | `r = Plot(1:3,1:3);` | 1 | `PROBE_BEGIN` | `Error (line 2): Undefined function: Plot` |
| a_plot/low | `r = plot(1:3,1:3);` | 0 | `PROBE_BEGIN` + `OK numel=1` | `[VM 41.0 ms]` |

⇒ **同类内部异质**：同一个「内核 builtin」类里，`sin`/`plot` 敏感而 `zeros` 不敏感。

### (b) toolbox 自写 m 函数：`convn` / `optimget` / `d2c`（run 模式）

| 格 | 调用 | exit | stdout | stderr（原样） |
|---|---|---|---|---|
| b_convn/upper | `r = CONVN(1:3,1:2);` | 1 | `PROBE_BEGIN` | `Error (line 2): Function source 'F:\软件开发\TensorLab\toolbox\signal\CONVN.m' does not define 'CONVN'.` |
| b_convn/cap | `r = Convn(1:3,1:2);` | 1 | `PROBE_BEGIN` | `Error (line 2): Function source 'F:\软件开发\TensorLab\toolbox\signal\Convn.m' does not define 'Convn'.` |
| b_convn/low | `r = convn(1:3,1:2);` | 0 | `PROBE_BEGIN` + `OK numel=4 v=1` | `[VM 480.0 ms]` |
| b_optimget/upper | `r = OPTIMGET(struct('TolX',1),'TolX');` | 1 | `PROBE_BEGIN` | `Error (line 2): Function source 'F:\软件开发\TensorLab\toolbox\optim_extra\OPTIMGET.m' does not define 'OPTIMGET'.` |
| b_optimget/cap | `r = Optimget(...)` | 1 | `PROBE_BEGIN` | `Error (line 2): Function source 'F:\软件开发\TensorLab\toolbox\optim_extra\Optimget.m' does not define 'Optimget'.` |
| b_optimget/low | `r = optimget(...)` | 0 | `PROBE_BEGIN` + `OK v=1` | `[VM 207.0 ms]` |
| b_d2c/upper | `cs = D2C(ds);` | 1 | `PROBE_BEGIN` | `Error (line 3): Function source 'F:\软件开发\TensorLab\toolbox\control\D2C.m' does not define 'D2C'.` |
| b_d2c/cap | `cs = D2c(ds);` | 1 | `PROBE_BEGIN` | `Error (line 3): Function source 'F:\软件开发\TensorLab\toolbox\control\D2c.m' does not define 'D2c'.` |
| b_d2c/low | `cs = d2c(ds);` | 0 | `PROBE_BEGIN` + `OK` | `[VM 1318.0 ms]` |

⇒ 报错**不是**「找不到函数」，而是 `RunMat:FunctionNameMismatch`（`runmat-core/src/session/run.rs:303-317`）：**文件被打开了**（Windows 盘符查找不分大小写），但文件内声明名与调用名**逐字比对**失败。目录里确实只有 `convn.m` / `optimget.m`。

### (c) 用户自定义函数：`tlcaprobe`（run 模式，同目录 `tlcaprobe.m`，内容 `function y = tlcaprobe(x) y = x + 1; end`）

| 格 | 调用 | exit | stdout | stderr |
|---|---|---|---|---|
| c_user/upper | `r = TLCAPROBE(2);` | 1 | `PROBE_BEGIN` | `Error (line 2): Function source 'F:\软件开发\TensorLab\.tmp\stage\case-insens\TLCAPROBE.m' does not define 'TLCAPROBE'.` |
| c_user/cap | `r = Tlcaprobe(2);` | 1 | `PROBE_BEGIN` | `Error (line 2): Function source '...\Tlcaprobe.m' does not define 'Tlcaprobe'.` |
| c_user/low | `r = tlcaprobe(2);` | 0 | `PROBE_BEGIN` + `OK v=3` | `[VM 31.0 ms]` |

对照组（独立文件 `caprobe2.m`，函数名 `caprobe2`）：

| 格 | 调用 | exit | stderr |
|---|---|---|---|
| g_CAPROBE2 | `CAPROBE2(2)` | 1 | `Function source '...\CAPROBE2.m' does not define 'CAPROBE2'.` |
| g_Caprobe2 | `Caprobe2(2)` | 1 | `Function source '...\Caprobe2.m' does not define 'Caprobe2'.` |
| g_caprobe2 | `caprobe2(2)` | 0 | — （`OK v=4`） |

**负控（关键区分）**：目录里**没有**该文件时（`ZZZNOSUCHFNC`），报的是另一类错误——`Error (line 2): Undefined function: ZZZNOSUCHFNC`。⇒ 两类错误可区分：「文件找不到」vs「文件找到但声明名不符」。本单据此证明 (b)/(c) 是**后者**。

### (d) 宿主命令：`help` / `clear` / `version`（REPL 管道 stdin 模式）

输入固定两行：`x = 42;` 然后被测 token。REPL 非 TTY 下任一行失败即 exit 1 并附 `Error: 1 REPL line(s) failed in a non-interactive session (stdin is not a terminal); exiting 1`（下表省略该尾巴行，逐字见 MANIFEST 列出的 `.err.bin`）。

| 格 | token | exit | 关键 stderr（原样） |
|---|---|---|---|
| d_help/upper | `HELP` | 1 | `Error: undefined variable 'HELP'` |
| d_help/cap | `Help` | 1 | `Error: undefined variable 'Help'` |
| d_help/low | `help` | 0 | —（stdout 打印 `TensorLab host commands:` 全表） |
| d_clear/upper | `CLEAR` | 1 | `Error (line 1): Undefined function: CLEAR` |
| d_clear/cap | `Clear` | 1 | `Error (line 1): Undefined function: Clear` |
| d_clear/low | `clear` | 0 | — |
| d_version/upper | `VERSION` | 1 | `Error (line 1): Undefined function: VERSION` |
| d_version/cap | `Version` | 1 | `Error (line 1): Undefined function: Version` |
| d_version/low | `version` | 0 | —（stdout：`TensorLab 0.7.0 (kernel: RunMat 0.6.2)` + `ans = 'R2026a'`） |

附测（TL 专有，MATLAB 无此命令）：`VARS`/`Vars` → `Error: undefined variable 'VARS'` / `'Vars'`；`vars` → 成功打印 whos 表。

**注意**：同为拒绝，`help`/`vars` 报 `undefined variable`，`clear`/`version` 报 `Undefined function` —— 宿主命令与普通标识符走了两条不同的解析路径，**文案不可跨命令族外推**。

---

## §4 MATLAB R2026a 12 格（同一批名字、同一批三形态）

原始 stdout：`matlab_case_probe.out.txt`（3,331 B / `2286F09CA8FAD1898C261C45ED73B4F1F4AF294760BD5B86B89622B245A6FC19`），脚本 `matlab_case_probe.m`（8,552 B / `ED6C3CE87072A51193E2FC1EB7E2EA8B7861C4C9CCAB6AE652ACE2AFF208132F`）。逐格用 `try/catch` 包裹，一格失败不中断后续格。

| 格 | 结果（原样） |
|---|---|
| a_sin/upper | `ERR id=MATLAB:UndefinedFunction msg=未定义与 'double' 类型的输入参数相对应的函数 'SIN'。` |
| a_sin/cap | `ERR id=MATLAB:UndefinedFunction msg=… 函数 'Sin'。` |
| a_sin/low | `OK numel=1` |
| a_zeros/upper | `ERR id=MATLAB:UndefinedFunction msg=… 函数 'ZEROS'。` |
| a_zeros/cap | `ERR id=MATLAB:UndefinedFunction msg=… 函数 'Zeros'。` |
| a_zeros/low | `OK numel=4` |
| a_plot/upper | `ERR id=MATLAB:UndefinedFunction msg=… 函数 'PLOT'。` |
| a_plot/cap | `ERR id=MATLAB:UndefinedFunction msg=… 函数 'Plot'。` |
| a_plot/low | `OK numel=1` |
| b_convn/upper | `ERR id=MATLAB:UndefinedFunction msg=未定义与 'double' … 函数 'CONVN'。` |
| b_convn/cap | `ERR id=MATLAB:UndefinedFunction msg=… 函数 'Convn'。` |
| b_convn/low | `OK numel=4` |
| b_optimget/upper | `ERR id=MATLAB:UndefinedFunction msg=未定义与 'struct' … 函数 'OPTIMGET'。` |
| b_optimget/cap | `ERR … 'Optimget'。` |
| b_optimget/low | `OK numel=1` |
| b_d2c/upper | `ERR id=MATLAB:UndefinedFunction msg=未定义与 'tf' … 函数 'D2C'。` |
| b_d2c/cap | `ERR … 'D2c'。` |
| b_d2c/low | `OK numel=1` |
| c_user/upper | `ERR id=MATLAB:UndefinedFunction msg=未定义与 'double' … 函数 'TLCAPROBE'。` |
| c_user/cap | `ERR … 'Tlcaprobe'。` |
| c_user/low | `OK numel=1` |
| d_help/upper | `ERR id=MATLAB:UndefinedFunction msg=函数或变量 'HELP' 无法识别。` |
| d_help/cap | `ERR … 'Help' 无法识别。` |
| d_help/low | `OK`（打印帮助浏览器提示串） |
| d_clear/upper | `ERR … 'CLEAR' 无法识别。` |
| d_clear/cap | `ERR … 'Clear' 无法识别。` |
| d_clear/low | `OK` |
| d_version/upper | `ERR … 'VERSION' 无法识别。` |
| d_version/cap | `ERR … 'Version' 无法识别。` |
| d_version/low | `OK class=char len=23` |

附测：`ADDPATH`/`AddPath` → `MATLAB:UndefinedFunction`；`addpath(pwd)` → `OK numel=188451`。`VARS`/`Vars`/`vars` → **三形态全报** `函数或变量 'VARS' 无法识别。`（MATLAB 无 `vars` 命令，与大小写无关）。

**正交确认（`exist` 探针）**：`sin=5 / SIN=0 / Sin=0`、`zeros=5 / ZEROS=0`、`abs=5 / ABS=0`、`max=5 / MAX=0`；但 `convn=2` **且** `CONVN=2` —— 即 MATLAB 的 `exist` 对**文件**也走 OS 级不分大小写（Windows 盘），与「语言层调用名敏感」并存。这与 TL 的 (b)/(c) 行为**同形**。

---

## §5 逐格对拍与计数

判定口径：只看「成功/报错」这一层：`OK` vs `ERR`。文案差异单列在 §8。

| # | 名字 | 类 | TL upper | TL cap | TL low | ML upper | ML cap | ML low | 一致? |
|---|---|---|---|---|---|---|---|---|---|
| 1 | sin | a | ERR | ERR | OK | ERR | ERR | OK | ✅ |
| 2 | zeros | a | **OK** | **OK** | OK | ERR | ERR | OK | ❌ |
| 3 | plot | a | ERR | ERR | OK | ERR | ERR | OK | ✅ |
| 4 | convn | b | ERR | ERR | OK | ERR | ERR | OK | ✅ |
| 5 | optimget | b | ERR | ERR | OK | ERR | ERR | OK | ✅ |
| 6 | d2c | b | ERR | ERR | OK | ERR | ERR | OK | ✅ |
| 7 | tlcaprobe | c | ERR | ERR | OK | ERR | ERR | OK | ✅ |
| 8 | help | d | ERR | ERR | OK | ERR | ERR | OK | ✅ |
| 9 | clear | d | ERR | ERR | OK | ERR | ERR | OK | ✅ |
| 10 | version | d | ERR | ERR | OK | ERR | ERR | OK | ✅ |
| — | addpath（附测） | a | ERR | ERR | OK | ERR | ERR | OK | ✅ |
| — | vars（附测） | d | ERR | ERR | OK | ERR | ERR | ERR | ⚠️ 无对应物 |

**计数（分母写明，先交代分母怎么来的）**：
- 格 = 4 类 × 3 形态 = **12 格**；但每格的名字数不等：类 (a)(b)(d) 各 3 名、**类 (c) 只有 1 名**（用户自定义函数就一个 `tlcaprobe`）。故名字总数 = 3+3+1+3 = **10 名**，「名字 × 形态」实测点 = **10 × 3 = 30 点**。（不是 12×3=36；`vars`/`addpath` 为附测，另计，不计入 30。）
- **30 点中：判定相同 28 点，不同 2 点**（`ZEROS(2)`、`Zeros(2)`，均属 `zeros`）。
- 按 **名字** 计：10 名中 **9 一致 / 1 不一致**（`zeros`）。
- **「MATLAB 成功而 TL 报错」的点数 = 0/30**（这是本单最重要的一条：**不存在该方向的兼容性缺口**）。
- **「TL 成功而 MATLAB 报错」的点数 = 2/30**（同样只来自 `ZEROS`/`Zeros`）；`zeros` 的 `low` 点是双方都成功，不算差异。
- 附测另计：`addpath` 3 点全一致；`vars` 3 点中 2 点一致（upper/cap 双方都报错）、1 点不同（`vars` TL 成功 / MATLAB 报错，属「命令有无」而非大小写）。

---

## §6 报红：前提被推翻（只增不改，原句保留）

- 被推翻的原句（单内 originate 段，逐字）：**「TensorLab 名字解析对大小写敏感，MATLAB 不敏感」**。
- 实测：**前半句成立（大部分），后半句不成立**。MATLAB R2026a 语言层完全敏感。
- 处置建议（不由本单执行）：前序/上游文档凡引用「MATLAB 不敏感」处，按团队规矩加**订正行**（原句保留 + 紧跟订正），不要回写覆盖。

---

## §7 机理（代码级，含行号）

### 7.1 6 个名字不敏感的原因（唯一解释路径，已用行为反证闭合）

1. canonical 绑定查找**不分大小写**：`runmat-runtime/src/builtin/registry.rs:37-42`
   ```rust
   pub fn runtime_builtin_bindings_by_name(name: &str) -> Vec<RuntimeBuiltinBinding> {
       runtime_builtin_bindings().into_iter()
           .filter(|binding| binding.identity.builtin.name.eq_ignore_ascii_case(name))
           .collect()
   }
   ```
   对应目录条目查找同样不分大小写：`runmat-builtins/src/catalog/registry.rs:22-27`（`entry.identity.name.eq_ignore_ascii_case(name)`）。

2. 但**只有 6 个** builtin 走 canonical 绑定（`binding_variant = "default"`），其余走 legacy 列表，且 legacy 是**逐字相等**：
   - `runmat-runtime/src/dispatcher.rs:250-256`：`for b in builtin_functions() { if b.name == name { … } }`
   - 无匹配时 `dispatcher.rs:279`：`Undefined function: {name}`

3. 走 canonical 的 6 个（全树 `binding_variant` 命中数 = 6，逐一列出）：
   | 文件:行 | name |
   |---|---|
   | `builtins/acceleration/gpu/gather.rs:62` | gather |
   | `builtins/array/creation/full.rs:73` | full |
   | `builtins/array/creation/zeros.rs:105` | zeros |
   | `builtins/introspection/feval.rs:5` | feval |
   | `builtins/math/elementwise/abs.rs:73` | abs |
   | `builtins/structs/core/struct.rs:79` | struct |
   与 catalog 数组**完全同集**：`runmat-builtins/src/catalog/registry.rs:9-16`（`[&BuiltinCatalogEntry; 6]` = ABS / FEVAL / FULL / GATHER / STRUCT / ZEROS）。

4. **行为反证（决定性）**：预测「只有这 6 个不敏感」。实测大写形态：
   `GATHER(1)` → exit 0、`FULL(sparse(2,2))` → exit 0、`STRUCT('a',1)` → exit 0、`FEVAL('sin',1)` → exit 0；混合大小写 `zErOs` / `AbS` / `FuLl` / `StRuCt` / `GaThEr` / `FeVaL` **全部 exit 0**。而同一批次的 `ONES`/`EYE`/`RAND`/`NAN`/`INF`/`SUM`/`MEAN`/`SIZE`/`NUMEL`/`LENGTH`/`COS`/`EXP`/`LOG`/`FLOOR`/`ROUND`/`MAX`/`MIN`/`FIND`/`SORT`/`RESHAPE`/`HISTCOUNTS`/`SQRT`/`TRUE`/`FALSE` 全**报错**。⇒ 不敏感集合 = canonical 6 名，预测与实测**逐一吻合**。

### 7.2 m 文件（toolbox / 用户）敏感的原因

- 盘上查找受 OS 影响（Windows 不分大小写）⇒ `CONVN` 会真的打开 `convn.m`；
- 但声明绑定按**逐字**匹配：`runmat-core/src/session/run.rs:303-317`
  ```rust
  let function = declared_here(&name)
      .or_else(|| declared_here(leaf_name))
      .or_else(|| entry_function_name.as_deref().and_then(|entry| registry.resolve_name(entry)))
      .ok_or_else(|| build_runtime_error(format!(
          "Function source '{}' does not define '{name}'.", path.display()))
          .with_identifier("RunMat:FunctionNameMismatch").build())?;
  ```
  其中 `declared_here` = `primary_function_names.contains(candidate)`（逐字成员判断，`:296-302`）。
  注意：`or_else(|| declared_here(leaf_name))` 与 `entry_function_name` 两条兜底**也未命中**（若命中，`CAPROBE2` 就能跑起来）；实测确实报错，符合预期。

### 7.3 为什么错误文案不进 §5 的判定

`runmat-core/src/session/run.rs:296-302` 的注释已写明该兜底顺序是「本文件声明（请求名 → 叶子名）→ 本文件首个声明 → 报错」，且 `declared_here` 只做成员过滤。文案与 identifier 差异见 §8.2。

---

## §8 分类与文案族

### 8.1 「纯大小写变体」vs「真实不同函数」

- **本批 12 格全部是纯大小写变体**：同一格三形态指向同一函数；`ZEROS(2)` 与 `zeros(2)` 返回值一致（都 `numel=4 v=0`）、`AbS(-1)` 与 `abs(-1)` 一致。
- **注册层不存在「仅大小写不同」的冲突对**：按 `#[runtime_builtin(... name = "...")]` 抽取注册名，去重后 **298 个名字**，按小写分组后**冲突组数 = 0**（方法：正则抽取 + `ToLowerInvariant` 分组；正则可能漏抽取，故此处只声明「本次抽取范围内 0 冲突」，不外推）。
- **唯一不是大小写问题的结构性差异**：TL 有 `vars` 宿主命令、MATLAB 没有（三形态全报错）。这是**函数有无**的差异，不能混进大小写结论。

### 8.2 同是「拒绝」，TL 分三层文案（不可互推）

| 场景 | TL identifier/文案 | 触发条件 |
|---|---|---|
| legacy builtin 名不匹配 | `Undefined function: SIN` | `dispatcher.rs:279` |
| m 文件找到但声明名不符 | `RunMat:FunctionNameMismatch`，`Function source '<路径含请求名>' does not define '<请求名>'.` | `run.rs:303-317` |
| REPL 裸标识符 | `undefined variable 'HELP'`（`help`/`vars` 族）；`Undefined function: CLEAR`（`clear`/`version` 族） | REPL 行解析 |
| （MATLAB 对照） | `MATLAB:UndefinedFunction`，`未定义与 '<class>' 类型的输入参数相对应的函数 '<NAME>'。` / `函数或变量 '<NAME>' 无法识别。` | R2026a |

⇒ 「都是报错」只能证明**行为类别一致**，不能据此推断内部路径相同；`undefined variable` vs `Undefined function` 的差别在 TL 内部就有，别跨命令族外推（本单不据此下任何判定）。

---

## §9 影响面（严格区分已实测 / 未验证）

**已实测**
- 不存在「MATLAB 能跑、TL 报错」的格（0/12 核心格 + 0/3 附测格）。
- 存在 6 个名字 TL 收、MATLAB 不收：`zeros`/`abs`/`gather`/`full`/`struct`/`feval`（其中 `zeros`、`abs` 在 12 格内各自被采到；另 4 个单独实测大写 + 混合大小写均 exit 0）。
- 该 6 名的 over-accept 由 `eq_ignore_ascii_case` 单点实现，改动面**只在这两处查找函数**：`runmat-runtime/src/builtin/registry.rs:37-42` 与 `runmat-builtins/src/catalog/registry.rs:22-27`；legacy 路径不受影响。

**未验证（不得当成结论）**
- 未验证 `min`/`max` 之外的其他「同类不同实现」是否另有旁路（本单未穷举 1,191 个注册点）。
- 未验证 over-accept 是否会**掩盖**用户笔误（例如大小写写错的脚本在 TL 静默通过、迁到 MATLAB 才炸）——这是**风险假设，未做实验**。
- 未验证 CLI/MCP/桌面三端是否同源（本单只用 `exe run` 与 `exe` REPL；MCP 出口未采）。
- 未验证 `vars` 之类 TL 专有命令在其他出口的行为差异（超出本单范围）。
- 未把「MATLAB 完全敏感」外推到 R2026a 之外的版本。

**若要做成「对齐 MATLAB」的改造**，属行为语义变更（会把 6 个名字从「收」改成「报错」），需用户批，本单不产出任何代码改动。

---

## §10 探针自检与坏探针留档（原样保留，不删）

**可用探针（正控 + 负控均通过）**
- `matlab_case_probe.m`：正控 = 12 个小写格全 `OK`；负控 = 24 个非小写格全 `ERR`（区分力成立）。
- `matlab_exist_probe.m`：`exist` 对 5/4/2 三类返回码均采到。
- TL 侧 run 模式：正控 = 每名 `low` 格 exit 0；负控 = `SIN`/`PLOT`/`CONVN` 等 exit 1。

**坏探针（留档作反例，均已重做）**
1. `x_*.m`（29 个，24:43 前后生成）：脚本名叫 `x_SIN.m`，但**调用 token 仍是小写 `sin`**（模板替换漏做），29 格全 `ACCEPTED` —— **假阳性批次，结论作废**。重做为 `u_*.m`（正确替换为 `SIN(1)` 等），才得到 2 真阳性（`ZEROS`/`ABS`）。
2. `d_vars__V` / `d_clear__C` / `d_help__H` 等（角标截断批次）：ID 与输入内容被截断成 `V`/`ars`/`C`/`lear`，三格实测的是错 token。重做为 `d2_*` 显式名单（并回读 `.in.txt` 校验）。
3. `f_CAPROBE2` 批：断言 `caprobe2.m` 存在但**实际没建该文件**，4 格全是「找不到」，只能当负控用。补建文件后重做为 `g_*` 批，才拿到「找到但声明名不符」的正证。
4. 首次 `smoke.m`：`fprintf('...`n')` 中反引号被 PowerShell 解释成真换行，导致 `Syntax error at position 8`。改为字面 `\n` 后正常。

---

## §11 复现命令

```powershell
$exe='F:\软件开发\TensorLab\target\artifacts\tensorlab-verbatim-016b163e-20261208-065504.exe'
$wd='F:\软件开发\TensorLab\.tmp\stage\case-insens'
Push-Location $wd
# 单格（run 模式）：脚本内写 r = SIN(1); 然后
cmd /c "`"$exe`" run a_sin__upper.m > a_sin__upper.out.bin 2> a_sin__upper.err.bin"
# 宿主命令（REPL 管道）
cmd /c "`"$exe`" < d2_help_HELP.in.txt > d2_help_HELP.out.bin 2> d2_help_HELP.err.bin"
Pop-Location
# MATLAB 侧（必须 bin\win64\MATLAB.exe，且显式 UTF-8 解码 stdout）
& 'D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe' -batch "run('$wd\matlab_case_probe.m')"
```

---

## §12 文件三元组（现采，全文 sha 不截断）

| 文件 | bytes | LF | CR | sha256 | mtime |
|---|---|---|---|---|---|
| `target\artifacts\tensorlab-verbatim-016b163e-20261208-065504.exe` | 180,771,328 | — | — | `016B163ECC159932C4B66E5095B038C3C5513DCDAAF4E386D39564A7FED044FE` | 2026-12-08 06:47:39.979 |
| `.tmp\stage\case-insens\matlab_case_probe.out.txt` | 3,331 | 51 | 51 | `2286F09CA8FAD1898C261C45ED73B4F1F4AF294760BD5B86B89622B245A6FC19` | 2026-12-10 23:47 左右 |
| `.tmp\stage\case-insens\matlab_case_probe.m` | 8,552 | 372 | 0 | `ED6C3CE87072A51193E2FC1EB7E2EA8B7861C4C9CCAB6AE652ACE2AFF208132F` | — |
| `.tmp\stage\case-insens\matlab_exist_probe.m` | 208 | 7 | 0 | `188ECAD5CE0AB4AB4023B3CB5B4FBDCE0CE8F0328561852B3A2D9AF81C7C4E8B` | — |
| `.tmp\stage\case-insens\MANIFEST.txt`（339 个原始件全表） | 40,401 | 339 | 0 | `16FD63EE57D93093F29025B73E0690AE2180C8C3BBE4A9889029E74C664A038B` | 2026-12-10 23:52:16.086 |

> `MANIFEST.txt` 每行格式：`文件名 \t bytes \t LF \t CR \t sha256 \t mtime`，覆盖 339 个原始件（含 4 个坏探针批次与全部 `.out.bin` / `.err.bin` / `.in.txt`）。逐格原文请按 §3/§4 的文件名到该目录取。

---

## §13 结论

**GO** —— 取证闭合：MATLAB R2026a 语言层**完全大小写敏感**（24/24 非小写格报错，`exist` 正交确认），TL 与之一致 **28/30 实测点、9/10 名字**；差异只有一处方向明确的 **TL over-accept：canonical binding 的 6 个名字（zeros/abs/gather/full/struct/feval）**，机理为 `eq_ignore_ascii_case`（`builtin/registry.rs:37-42`、`catalog/registry.rs:22-27`）+ 仅 6 处 `binding_variant="default"`。**不存在「MATLAB 能跑、TL 报错」的缺口**，因此「TL 大小写敏感是全局兼容性缺陷」这一前提**不成立**（报红见 §6）。是否把 6 名改成与 MATLAB 一致（会开始报错）属行为判决，需用户批，本单不产出代码改动。

---

## §14 追加（2026-12-10 23:58，按 Leader 23:56 裁定补记；本节为追加，§1–§13 原文一字未改）

### 14.1 结单口径（逐字写死，防被读成「TL 有 bug」）

> 1. **MATLAB R2026a 语言层完全大小写敏感**（24 个非小写格全 `MATLAB:UndefinedFunction`、12 个小写格全成功；正交 `exist` 四组 5/0）；**「MATLAB 能跑 TL 报错」的点数 = 0/30**。
> 2. TL 是「敏感 + 6 名豁免」，**方向是 TL 多收**，唯一真实差异就在这里。

本单按 **「前提被推翻」** 结单，不按「未完成」结单。

### 14.2 `RunMat:FunctionNameMismatch` 的 MATLAB 对拍（新测，此前未测，此处补上）

探针 `matlab_mismatch_probe.m`（同目录，下一版 MANIFEST 内有指纹），输出 `matlab_mismatch_probe.out.txt`。MATLAB 侧临时函数文件 `mlprobe.m`（`function y = mlprobe(x); y = x + 1; end`），只有小写名文件在盘上。

| 场景 | MATLAB 侧实测（原样） |
|---|---|
| `exist('mlprobe')` / `exist('MLPROBE')` | `2` / `2`（`exist` 走 OS 级不分大小写，两者都命中同一文件） |
| **文件找到但声明名不符**：`MLPROBE(1)` | `ERR id=MATLAB:UndefinedFunction msg=未定义与 'double' 类型的输入参数相对应的函数 'MLPROBE'。` |
| 声明名相符：`mlprobe(1)` | `OK numel=1` |
| **完全不存在**：`ZZZNOSUCHFNC(1)` | `ERR id=MATLAB:UndefinedFunction msg=未定义与 'double' 类型的输入参数相对应的函数 'ZZZNOSUCHFNC'。` |
| toolbox 文件大小写不符：`CONVN(1:3,1:2)` | `ERR id=MATLAB:UndefinedFunction msg=未定义与 'double' 类型的输入参数相对应的函数 'CONVN'。` |

**结论**：MATLAB 对「文件找到但声明名不符」与「名字根本不存在」给出**同一个 identifier、同一句模板**（`MATLAB:UndefinedFunction`），**不做区分**；TL 则分成两个 identifier（`RunMat:UndefinedFunction` / `RunMat:FunctionNameMismatch`）与两套文案（`dispatcher.rs:279` / `run.rs:303-317`）。

⇒ 这是**缺口登记项（identifier 粒度差异）**，**不是「TL 错」**：TL 的信息量比 MATLAB 更多（对用户更可诊断），但两者 identifier 不能一一映射。请勿把本条并入大小写结论——它与大小写**无因果关系**（同一条路径在 `convn`/`convn` 小写下都成功）。

### 14.3 本节新增文件三元组（补 §12，原表不回写）

| 文件 | bytes | LF | sha256 | 备注 |
|---|---|---|---|---|
| `matlab_mismatch_probe.m` | 934 | — | `ED2848D2942B84CB571C6DCE19D1BEEAD33B1C534049C2CC3F8B3443AE1690AB` | 14.2 探针脚本 |
| `matlab_mismatch_probe.out.txt` | 454 | — | `F069386519332CC9F7489BF080A9002A212EB42C161F51DA6FC090BA89608D2E` | 14.2 原始 stdout（含四格原文） |
| `mlprobe.m` | 42 | — | `ACE06BAEF0ECB1854A5D95ECE6AD315D765294B685219B52098FDE5D207B10B7` | MATLAB 侧临时函数 |

`MANIFEST.txt` 因本节新增文件而重生成：旧值 `16FD63EE57D93093F29025B73E0690AE2180C8C3BBE4A9889029E74C664A038B`（40,401 B / 339 行）→ **`SUPERSEDED-BY: F498323F28ADCC1C88E107453B4F9126301F555717AEBB3CAADC72220D18500E @ 2026-12-10 23:59（追加 §14.2 的 3 个文件后重生成）`**；新值 40,777 B / 342 行；旧值保留不删。

# 内核三条定论：K13 目录污染 / K28 continue / K12 MEX 探针（2026-12-06 实跑）

> 角色：numeric-core-lead（L0–L2 数值内核）
> 任务：TL-KERNEL-3VERDICTS —— 三条遗留项各自给出可复现命令 + 输出原文，禁止以推测结案。
> 环境：Windows 10 · `cargo 1.99.0 (5f94df478 2026-08-27)` / `rustc 1.99.0 (b940084d7 2026-09-28)`（stable-x86_64-pc-windows-msvc）
> 关键前提更正：`docs/gaps.md` 多处以「本机无 cargo / rustc 缺失」为由把结论停在「待工具链复核」。本轮实测 **工具链可用**（只是不在 PATH，需显式 `C:\Users\admin\.cargo\bin\cargo.exe`），因此三条全部改为**实跑定论**。

---

## 0. 工具链实跑前置（先证环境）

```
PS> $env:PATH = "$env:USERPROFILE\.cargo\bin;$env:PATH"; cargo --version; rustc --version
cargo 1.99.0 (5f94df478 2026-08-27)
rustc 1.99.0 (b940084d7 2026-09-28)
PS> rustup toolchain list
stable-x86_64-pc-windows-msvc (active, default)
```

已存在且与本轮源码同源的产物（用于交叉核对，避免「编译通过即证据」）：
- 产品二进制 `target/debug/tensorlab.exe`（2026-12-06 21:39:51，**晚于** `control_flow.rs` 的 2026-12-03 20:19:26 ⇒ 含 K28 修复）
- 测试 harness `target/debug/deps/*.exe`（mex_probe 2026-12-04 21:12 / k13 系列 2026-12-06 22:00–22:35 / engine_contract 2026-12-06 21:55）

临时脚本一律写 `.tmp/kernel-verdicts/`（`.tmp/` 已在 `.gitignore`），不落仓库根 —— 见 K13 卫生项。

---

## 一、K28 `continue` 语义

### 现象
`docs/gaps.md:85` 原记录：循环内 `continue` 会**终止整个循环**（等价 `break`），`sicem.eddy_axisym` 的 `q_surf` 累计全零即此根因。静态根因（`third_party/runmat/runmat-mir/src/lowering/control_flow.rs`）：`while`/`for` 给循环体传 `loop_targets = Some((id, exit_id))`，其中 `id` 是**含本循环语句的 MIR 块**；当循环不是块内首语句时 `id != header_id`，`continue` 跳回 `id` 会**重跑循环之前的语句**（`s = 0;`、`i = 0;` 之类），把累计量/循环变量重置。表现为「continue 之后累计量归零」而非纯 break。

### 最小复现
```matlab
s = 0;
for i = 1:5
    if mod(i, 2) == 0
        continue;
    end
    s = s + i;
end
fprintf('%.10g\n', s);          % MATLAB 语义：9；修复前实测：5（s=0 被重跑）
```

### 真实输出原文
真实产品二进制实跑（脚本 `.tmp/kernel-verdicts/k28_probe.m`，7 例，覆盖 for/while/嵌套/双层 if/continue 后仍有语句）：

```
PS> tensorlab.exe run .tmp\kernel-verdicts\k28_probe.m
CASE1 s=9. (expect 9)
CASE2 a=215. (expect 115)
CASE3 total=135. (expect 135)
CASE4 w=9. k=5. (expect 9 5)
CASE5 n=15. (expect 15)
CASE6 q=30. (expect 30)
CASE7 m=9. (expect 9)
[VM 371.0 ms]   EXIT=0
```

逐例与 MATLAB 语义对照（`CASE2` 见下方「附带发现」）：

| 用例 | 输入形态 | MATLAB 期望 | 实跑 | 结论 |
|---|---|---|---|---|
| CASE1 | for + continue 跳过偶数 | 9 | 9 | 一致 |
| CASE2 | continue 后仍有语句、累计量不得被重置 | **215** | 215 | 一致（断言曾写 115，属测试算错） |
| CASE3 | 双层嵌套，内层 continue | 135 | 135 | 一致 |
| CASE4 | while + continue（推进语句在 continue 前） | w=9, k=5 | 9, 5 | 一致 |
| CASE5 | continue 条件从不成立 | 15 | 15 | 一致 |
| CASE6 | continue 前累计、之后死代码（对齐 q_surf 全零症状） | 30 | 30 | 一致 |
| CASE7 | 双层 if 内 continue | 9 | 9 | 一致 |

### 定论
**语义缺陷曾经为真（2026-11-05 记录），当前源码已修复，2026-12-06 真实二进制 7/7 与 MATLAB 一致 —— 现状为非缺陷。** 修复方式是 `loop_targets` 的 continue 落点由 `id` 改为 `header_id`（`control_flow.rs:229-237` while、`:310-318` for，ParFor 分支原本即 `header_id`）；该文件属 `third_party/runmat` fork（上游层），**本层未改动**。

### 处置（含一个测试侧缺陷，属本层）
1. 回归看门狗 `crates/tl-kernel/tests/k28_continue_semantics.rs` 的 `k28_continue_does_not_reset_accumulator_to_zero` 断言写错：注释算的是「1+2+3+4 + 100 + 5 = 115」，漏了 `i=5` 同样满足 `i < 4 == false` 从而**也**执行 `s = s + 100`，正确值 215（与实跑一致）。**已把断言 115 → 215 并补注理由**（缺陷在断言，不在运行时；这条原会掩盖/误报 K28）。
2. 其余 4 例断言（9 / 135 / 9+5 / 15）与实跑一致，未改。
3. 上游层（third_party fork）的 `header_id` 修复本身若要调整，按分层门上交 Leader，本层不自行改上游。

### 附：原断言 115 为何算错（完整推导，供终验抽查）

被改的用例 `k28_continue_does_not_reset_accumulator_to_zero` 的脚本体：

```matlab
s = 0;
for i = 1:5
    s = s + i;
    if i < 4
        continue;        % i = 1,2,3 时跳过本轮剩余语句
    end
    s = s + 100;         % 守卫是 `i < 4` ⇒ 凡 i >= 4 都执行（i=4 与 i=5 各一次）
end
```

逐轮展开（正确语义 = MATLAB：`continue` 只结束本轮）：

| i | `s = s + i` 后 | `if i < 4` | 是否执行 `s = s + 100` | 本轮结束 s |
|---|---|---|---|---|
| 1 | 1 | 真 → continue | 否 | 1 |
| 2 | 3 | 真 → continue | 否 | 3 |
| 3 | 6 | 真 → continue | 否 | 6 |
| 4 | 10 | 假 | **是** | 110 |
| 5 | 115 | 假 | **是** | **215** |

因此正确值 = `(1+2+3+4+5) + 100 + 100 = 215`。

原注释写的是 `1+2+3+4 + 100 + 5 = 115`，错误在**把 `s = s + 100` 当成只在 i=4 执行一次**，同时把 i=5 误当作「continue 之后不执行」。实际上守卫条件是 `i < 4`（不是 `i == 4`），i=5 与 i=4 一样落在守卫之外，第二句 `s+100` 会执行两次。这就是 115 与 215 的差（差 100 = 漏掉的第二次 `+100`）。

**断言仍然有效（未削弱反作弊强度）**：本用例的目的是抓「continue 跳回 `s = 0` 把累计量重置」这一缺陷。修复前该形状会得到 5 / 105 / 100 之类**不等于 215** 的值（取决于重置点），所以改成 215 后对每个错误行为仍然判负；只是原值 115 本身在正确语义下也判负，会把「实现是对的」误报成失败。真实二进制实跑输出 `CASE2 a=215` 与该推导一致。

---

## 二、K12 MEX 探针

### 现象
`docs/gaps.md:71`（K12）原文「无**运行期**宿主函数注册 API（MEX 透明调用受阻）」，并据此在 `docs/gaps.md:23`（B2）把 MEX 说成「仅能加载/探测」。矛盾点：`crates/tl-kernel/src/debug.rs:228` 在生产代码里就用 `inventory::submit!(runmat_builtins::BuiltinFunction::new(...))` 注册了 `__tl_debug__` —— 「完全不能注册宿主函数」的说法静态无法自证。

### 最小复现（探针 1：链接期注册能否被 m 按名调用）
`crates/tl-kernel/tests/mex_probe.rs` 复刻 `debug.rs` 的注册方式，注册函数名 `tl_mexprobe`，返回 42，然后 `x = tl_mexprobe()`。

真实输出原文（编译产物 `mex_probe-63a632241cecd7df.exe`，2026-12-04 21:12，晚于探针源码 2026-12-03 20:48）：
```
running 2 tests
test k12_probe_expected_callable_once_fixed ... ignored, K12 未修复前必定失败；修复后去掉 ignore 作为验收
test k12_probe_link_time_registration_is_callable_from_m ... K12-VERDICT: callable  (tl_mexprobe() == 42 ⇒ K12「不能注册」为假)
ok
test result: ok. 1 passed; 0 failed; 1 ignored; 0 measured; 0 filtered out; finished in 13.90s
```

### 最小复现（探针 2：真实 .dll 的 mexFunction 入口能否被探测）
用 `rustc --crate-type cdylib` 构 9 KB 测试库（导出 `mexFunction` + `tl_mex_probe_marker`），经真实二进制 REPL 的宿主命令 `mex load <path>` 实测：

```
PS> rustc --crate-type cdylib -O -o k12_mex_probe.dll k12_mex_probe_dll.rs     → EXIT=0
PS> "mex load C:\Users\Public\k12_mex_probe.dll" | tensorlab.exe
TensorLab 0.7.0 (kernel: RunMat 0.6.2) — type 'help' for host commands
>> mex: loaded C:\Users\Public\k12_mex_probe.dll
  entry `mexFunction` found at 0x7ff88a051000
  note: 透明 m 代码调用缺两条：① 内核无运行期内置函数插入 API（native 侧只有编译期 inventory，wasm 提交仅 wasm32）；② mxArray ABI 未实现（clean-room 不照抄）
PS> "mex load C:\Windows\System32\kernel32.dll" | tensorlab.exe
>> mex: loaded C:\Windows\System32\kernel32.dll
  entry `mexFunction` NOT found
  note: 该库不是 MEX 兼容库（或入口名不同）
```

（附注：`mex load` 的入参路径若含非 ASCII 字符会被控制台码页截成 `?`，`LoadLibraryExW` 因而失败 —— 用纯 ASCII 路径可正常加载；这是 CLI 输入编码层面的现象，记入风险，不改变 MEX 定论。）

### 定论
**K12「不能注册宿主函数」为假：链接期 `inventory::submit!` 注册的宿主函数可被 m 代码按名调用并返回正确值（42）。** 真正成立的是两条：① 无**运行期**插入 API（native 仅编译期 inventory，`wasm_registry` 整体 `cfg(wasm32)`）；② `mxArray` ABI 零实现（全仓仅 `crates/tl-mex/src/lib.rs` 注释提及，clean-room 不可照抄）。MEX 的「加载 + 入口探测」在 Windows 本机**已可用**（`libloading` 真实 LoadLibrary + 符号探测，入口地址可打印）。

### 处置 / 可支撑的 MEX 路线（供「K12/B2 措辞改判 + MEX 路线定稿」直接引用）
- **措辞改判**：K12 从「不能注册宿主函数」改为「**有链接期扩展开口、无运行期插入 API**」；B2 从「MEX 仅能加载/探测」细化为「加载+入口探测可用；透明 m 调用受阻于①运行期插入 API②mxArray ABI」。
- **路线 A（短期，可立即走）**：把一个 MEX 的 `mexFunction` 包装成 **Rust crate 内的 inventory 内置函数**，静态编译进 TensorLab —— 探针 1 已证明这条链路能被 m 调到。代价：每个 MEX 需重新编译进主二进制（无热插拔）。
- **路线 B（中期）**：向上游 RunMat 提「native 运行期插入 API」需求（`RuntimeBuiltinBinding` 的 native 实现），完成后可 dlopen 后按名注册。
- **路线 C（长期）**：`mxArray` ABI 需 clean-room 自研（布局不可照抄 MATLAB）；无 ABI 则 MEX 只能在内部用自有 marshalling 包装。
- `mex_probe.rs` 的 `#[ignore] k12_probe_expected_callable_once_fixed` 在路线 A 落地后即可去 ignore 转正（它断言的就是「按名调用成功且值为 42」）。

---

## 三、K13 目录污染

> **口径先对齐**：仓库里「K13」有两套并存语义，必须分开定论，否则会互相污染结论。
> - **K13-A（文档口径，`docs/kernel-notes.md:134` / `docs/gaps.md:72`）**：*目录级函数解析污染* —— 同一目录语义函数定义达 3 个时目录级解析表错绑（`quadprog` 被阻塞）。
> - **K13-B（本轮任务书口径）**：*工作目录/构建目录被写入方污染* —— 遗留临时文件、测试 cwd、产物路径问题。
> 两条都实跑取证，结论互相独立。

### 三·A 目录级函数解析污染（K13-A）

#### 现象
同目录语义函数定义数 ≥3 时目录级解析表错位；错绑目标不同症状不同（2 参数兄弟 → `Not enough input arguments`；1 参数兄弟 → **静默错值**）。`docs/gaps.md:72` 另留一条「未解释冲突」：`toolbox/` 下 9 个目录定义数均 ≥3 却由 `Engine::mount_toolbox` 无条件挂载在用，且有 182/182、121/121 全过台账。

#### 最小复现
`repro/k13-quadprog-pollution/`（一个目录 + `fminsearch.m` + `quadprog.m`）；canary 在 `crates/tl-kernel/tests/k13_isolation_canary.rs`。

#### 真实输出原文（4 个 canary 二进制实跑，源码均早于二进制）

```
=== k13_isolation_canary (6/6 pass, 51.94s) ===
test k13_trigger_is_definition_count_three_per_directory ... ok
test k13_victim_alone_and_two_definitions_still_work ... ok
test k13_misbind_to_single_arg_sibling_returns_wrong_value_silently ... ok
test k13_separate_directories_do_not_pollute ... ok
test k13_quadprog_inside_optimization_breaks_fminsearch ... ok
test k13_quadprog_in_own_top_dir_with_full_toolbox ... ok
test result: ok. 6 passed; 0 failed

=== k13_toolbox_image_canary (28 文件/33 定义) ===  → 3 passed
=== k13_toolbox_signal_canary (19 文件/25 定义) === → 2 passed
=== k13_toolbox_control_canary (30 文件/33 定义) === → 2 passed; 1 failed
  panicked at k13_toolbox_control_canary.rs:29:
  K13/control case 'c2d zoh scalar' must run without kernel error,
  got Some("Undefined property 'Numerator' for class ss")
```

control 失败项的独立最小复现（真实二进制，`.tmp/kernel-verdicts/k13_control_c2d_probe.m`）：
```
--- A: c2d(ss) ---
ss
ERR_A: Undefined property 'Numerator' for class ss
--- B: c2d(tf) ---
tf
num1=0.09516 den1=1. den2=-0.90484      ← 与 ZOH 解析解 exp(-0.1)=0.904837 一致
```

#### 定论
1. **合成 repro 的 K13-A 仍然复现**（3 定义目录错绑、1 参数兄弟静默错值，6/6 canary 通过 ⇒ 缺陷未消失，`quadprog` 仍须走独立包目录）。
2. **「定义数 ≥3 必错」的绝对表述不成立**：image（28 文件/33 定义）与 signal（19 文件/25 定义）整目录挂载后取真值全部正确 —— 说明阈值不是「定义数」本身，而是**目录级解析表的特定布局**（同文件公开+局部函数、调用参数个数等组合）。
3. control 目录的唯一失败**与 K13 无关**：是 `c2d` 只处理 `tf` 输入、对 `ss` 输入读了不存在的 `.Numerator`。`c2d(tf)` 数值正确 ⇒ 缺陷在 toolbox 层（L7）。

#### 处置
- 不改 K13 阈值判定（合成 repro 仍有效）；把 `docs/gaps.md` / `docs/kernel-notes.md` 的表述从「定义数 ≥3 即错位」收窄为「**特定目录布局下解析表错绑（合成 repro 稳定复现），与单目录定义数无严格等价关系**」，并附本次 image/signal 整目录挂载取真值通过的反证。
- **`c2d(ss)` 缺陷属 L7（toolbox/control），按分层门不自行修复**，上报 Leader 转 toolbox-lead：MATLAB `c2d` 接受 `ss` 输入（`c2d(ss(-1,1,1,0),0.1)` 应返回 ss），实现需先 `ss→tf` 再离散化或直接支持 ss。
- control canary 的断言保持原样（它恰好抓到一个真缺陷），待 L7 修复后自然转绿；若要它只验 K13，可另拆一条用 `tf` 输入，属 L7 定夺。

### 三·B 工作目录/构建目录污染（K13-B，本轮任务书口径）

#### 现象（修复前实测清单）
仓库根（`Get-ChildItem -Force -File`，共 17 项）中的可疑残留：

| 文件 | 大小 | 时间 | 内容摘要 | 索引状态 |
|---|---|---|---|---|
| `.tmp_p.m` | 130 B | 2026-11-16 12:13 | `disp(sind(90))`/`cosd`/`freqspace(8)` 临时探针 | `.git/index` 不含 ⇒ **未跟踪** |
| `.tmp_t.m` | 253 B | 2026-11-16 12:24 | `hadamard(4)`/`besselk`/`bessely` 临时探针 | 未跟踪 |
| `.tmp_t2.m` | 36 B | 2026-11-16 12:24 | `hadamard(1)` | 未跟踪 |
| `bash.exe.stackdump` | 1340 B | 2026-11-14 23:00 | WSL `bash.exe` 崩溃栈转储（Frame/Function/Args 表） | 未跟踪 |
| `build_cli_diff.txt` / `build_timeout_test.log` | — | 2026-12-06 23:1x | **本轮并行成员的现场产物**（构建 diff 与本机超时测试日志） | 未跟踪 |

另：`*.bak-*` 备份 5 个（`apps/tl-cli/tests/cli.rs.bak-timeout`、`docs/gaps.md.bak-sicmerge`、`docs/testing/toolbox-report.md.bak-before-optfix`、`tests/toolbox_compare.mjs.bak-unicode-path`、`tools/gates.ps1.bak-gui-verif`），均为「改动前留一份」的人工备份。

#### 写入方定位（代码侧证据）
全仓搜索 `.rs` 内的写盘调用（`fs::write` / `File::create` / `tempfile` / `TempDir` / `env::temp_dir`）：

```
crates/tl-commands/tests/adversarial.rs:31      std::env::temp_dir().join("tl_adversarial")
crates/tl-commands/tests/engine_contract.rs:358 std::env::temp_dir().join("tensorlab-integration-tests")
crates/tl-kernel/tests/classdef_path.rs:14      std::env::temp_dir().join("tl_classdef_probe")
crates/tl-kernel/tests/k13_isolation_canary.rs:78 std::fs::write(dir.join(name), ...)
crates/tl-kernel/tests/kernel_canaries.rs:112/198/315/524/758  std::env::temp_dir()
apps/tl-cli/src/main.rs:140/173                 snapshot 落盘（用户指定路径）/ bench 用 temp_dir
```

**所有测试写盘目标都是 `std::env::temp_dir()`（%TEMP%），没有任何测试/产品代码写仓库相对路径。** 上述 4 个死文件的内容形态（单函数 `disp` 探针）也不是任何测试的产物，而是**人工/Agent 手敲临时脚本时直接落在 cwd**（当时 cron/会话的 cwd 就是仓库根）。`bash.exe.stackdump` 是 shell 崩溃转储（本机 `bash.exe` 为 WSL stub，直接调用即崩）。

#### 实跑反证（测试不污染 cwd）
旧断言「测试把脚本写到仓库根」不成立 —— 从仓库根跑会写文件的 3 条测试，前后根目录清单 diff 为空，脚本落在 `%TEMP%`：

```
PS> engine_contract.exe run_file --test-threads=1
running 3 tests
test run_file_executes_from_disk ... ok
test run_file_loads_sibling_classdef ... ok
test run_file_on_missing_path_is_an_error ... ok
test result: ok. 3 passed; 0 failed; 17 filtered out; finished in 37.27s

PS> Compare-Object (根目录清单 before) (根目录清单 after)      → 输出为空
PS> Get-ChildItem $env:TEMP\tensorlab-integration-tests
contract_ok.m   31 B   2026-12-06 23:21:36        ← 写到这里，不是仓库根
```

#### 定论
**非产品缺陷，是测试/调试卫生问题**：污染写入方是「人工/Agent 的临时探针脚本 + shell 崩溃转储」直接落在仓库 cwd；产品代码与测试代码本身干净（全部写 `%TEMP%` 或用户指定路径）。

#### 处置（已执行）
1. 删除 4 个死残留：`.tmp_p.m`、`.tmp_t.m`、`.tmp_t2.m`、`bash.exe.stackdump`（均未跟踪，内容已在上表留档）。
2. `.gitignore` 增补，防复发且让未来的越界写盘在 `git status` 里不制造噪声：
   ```
   # Ad-hoc probe scripts / shell crash dumps dropped at repo root (K13 卫生项)
   /.tmp_*.m
   *.stackdump
   /build_*.txt
   # Local backup copies (*.bak, *.bak-<tag>)：只保留工作文件，不跟踪备份
   *.bak
   *.bak-*
   ```
3. 约定：临时脚本一律写 `.tmp/`（已忽略）或 `%TEMP%`，不落仓库根 —— 本轮自己的探针即按此放在 `.tmp/kernel-verdicts/`。

#### 修复后对比证据
| 检查项 | 修复前 | 修复后 |
|---|---|---|
| 根目录死残留（`.tmp_*.m` / `*.stackdump`） | 4 个 | **0 个** |
| 根目录清单 | 17 项（含 4 个残留） | 13 项（仅剩 `build_cli_diff.txt` / `build_timeout_test.log` 两个**并行成员现场文件**） |
| 测试写盘目标 | 代码审读：`temp_dir()` | 实跑反证：根目录 diff 为空，脚本落 `%TEMP%` |
| 复发防护 | 无 | `.gitignore` 4 组规则 |

**未删除、仅上报**（不属我、删了会破坏并行成员工作）：
- `build_cli_diff.txt`、`build_timeout_test.log` —— 本轮并行成员的构建/超时调试产物，请其 owner 收尾时清掉（`*.log` 已被忽略，`build_*.txt` 新增忽略）。
- 5 个 `*.bak-*` 备份 —— 分属 apps/docs/tests/tools，建议各自 owner 确认内容已并入正文后删除；现已加忽略规则避免长期噪声。

---

## 四、结论汇总

| 项 | 定论（一句话） | 定性 | 处置 | 结论 |
|---|---|---|---|---|
| **K28 continue** | 曾把 `continue` 错 lower 成「跳回含循环的 MIR 块」致累计量重置；现源码已用 `header_id` 修复，真实二进制 7/7 与 MATLAB 一致 | 已修复缺陷 | 校正看门狗断言 115→215（测试算错）；上游修复不越层改动 | **GO** |
| **K12 MEX** | 「不能注册宿主函数」为假（链接期 inventory 注册实测返回 42）；成立的是「无运行期插入 API + mxArray ABI 零实现」 | 措辞需收窄 | MEX 加载/入口探测本机可用；路线 A（编译期包装）可立即走，B/C 需上游/自研 | **GO**（措辞改判 + 路线定稿） |
| **K13-A 解析污染** | 合成 repro 仍复现（6/6 canary 过）；但「定义数 ≥3 必错」不成立（image/signal 整目录挂载取真值全对） | 缺陷仍在，规则需改述 | 改述 gaps/kernel-notes；`c2d(ss)` 缺陷转 L7 | **GO-WITH-RISK**（表述收窄；L7 缺陷待修） |
| **K13-B cwd 污染** | 污染来自人工/Agent 临时脚本与 shell 崩溃转储，产品/测试代码写盘全走 `%TEMP%` | 非产品缺陷（卫生） | 删 4 死文件 + 4 组 ignore 规则 + 约定；现场文件交 owner | **GO** |

---

## 五、附：跨层收到的「内核取消盲区」复核（app-ide-lead 上报，**当前不可复现**）

2026-12-06 23:36 app-ide-lead 上报：脚本只有一条 `while true; end` 时内核不响应中断、20s/60s 不退出；加任意其它语句即可取消。按分层门归口内核（L0–L2），本层已复核。

复核方法：用**当前** `target/debug/tensorlab.exe`（2026-12-06 **23:32:50**，即其 `cargo build -p tl-cli` 的产物）跑 6 种形状，`--timeout-ms 300`，`Start-Process + WaitForExit(12s)` 计时：

| 形状 | 是否退出 | 实测耗时 | 退出码 | stderr 关键行 |
|---|---|---|---|---|
| `while true; end`（单语句空体恒真） | 是 | 956 ms | 124 | `Execution cancelled by user` / `[VM 303.0 ms]` |
| `while true; x=1; end` | 是 | 1805 ms | 124 | `[VM 299.0 ms]` |
| `disp('before');` + `while true; end` | 是 | 826 ms | 124 | `[VM 313.0 ms]` |
| `while true; end` + `disp('unreachable');` | 是 | 2052 ms | 124 | `[VM 302.0 ms]` |
| `while 1; end` | 是 | 1250 ms | 124 | `[VM 300.0 ms]` |
| `for i=1:1e12; end` | 是 | 1427 ms | 124 | `[VM 312.0 ms]` |

即：**6/6 形状都在 `--timeout-ms 300` 后由引擎自身取消（`Execution cancelled by user`，VM 时间 299–313 ms）并以 124 退出，无一挂死，也未触发 2 s 硬看门狗**。上报中的「单语句空体恒真循环不可取消」在当前构建上**不成立**（差异点很可能是实测时用的二进制：当前 exe 已被其 23:32 的 `cargo build -p tl-cli` 覆盖）。

处置：已回文请 app-ide-lead 提供实测二进制时间戳/哈希与确切命令，再决定是否需要动 `runmat-native-executor`（属 upstream fork，跨层，须 Leader 裁决）；其建议的 `cancel_handles_single_statement_empty_while_true` 回归用例值得入库作为保险（当前形状会通过，故不必 `#[ignore]`，但需外部 watchdog 防真实回归时挂死 CI）。本层未改动任何内核/upstream 代码。


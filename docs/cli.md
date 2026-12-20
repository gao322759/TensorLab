# CLI 参考（`tensorlab`）

二进制：`target/debug/tensorlab`（Windows 为 `.exe`），来自 `apps/tl-cli`。

## 用法

```
tensorlab                     进入交互式 REPL
tensorlab run <script.m>      执行脚本文件
tensorlab snapshot <out.tlsession> <script.m>   执行后落盘 workspace 快照
tensorlab resume <session.tlsession> <script.m> 从快照恢复后继续执行
tensorlab bench               JIT/性能基准（重复执行以进入 JIT 层）
tensorlab help | --help | -h  列出宿主命令
tensorlab version | --version 打印版本
```

全局选项 `--timeout-ms <ms>`（放在子命令前后均可）：覆盖执行超时，
缺省读环境变量 `TENSORLAB_RUN_TIMEOUT_MS`，再回落到三端统一默认 30 s。
参数接受任意 `u64` 毫秒、无上限要求，`1` 也合法；`0` 表示不设超时（同时跳过协作式
超时与硬看门狗）。批量长任务应给**有限的较大预算**（如 `--timeout-ms 600000`）而不是
`0`：`0` 遇到真死循环时不再有任何兜底。详见下文「超时」。

未知子命令 → 退出码 1，stderr 输出 `unknown command '<x>'. usage: tensorlab [run <script.m> | snapshot <out.tlsession> <script.m> | resume <session.tlsession> <script.m> | bench [--no-jit] [--aot] | help | version] [--timeout-ms <ms>]`。

## `run` 子命令

```bash
tensorlab run demos/fft_demo.m
```

- 脚本内容作为一次 `Engine::run` 执行
- 控制台输出 → **stdout**
- `[VM 27.0 ms]` / `[JIT ...]` 状态行 → **stderr**（便于 `tensorlab run x.m > out.txt` 只取纯输出）
- 出现运行时错误：错误消息 → stderr，**退出码 1**
- 文件不存在：退出码非 0
- 缺少 `<script.m>` 参数：stderr 输出 `usage: tensorlab run <script.m>`，退出码非 0

### 退出码

| 码 | 含义 |
|---|---|
| 0 | 成功（含脚本无输出；REPL 会话正常退出且**没有**未捕获错误，或 REPL 跑在终端上） |
| 1 | 运行时错误 / 文件不存在 / 用法错误 / 未知子命令 / **非交互 REPL 会话内出现过未捕获错误** |
| 124 | 执行超时（coreutils `timeout` 约定） |

> **REPL 的退出码取决于 stdin 是不是终端**（2026-12-07 明确约定，此前是「未约定」）：
> stdin 是**管道 / 重定向**（CI、`echo ... | tensorlab`）时，会话内只要有一行出现
> 未捕获错误（含行超时），EOF / `exit` 时的退出码就是 **1**；全程无错还是 **0**。
> stdin 是**终端**（人工交互）时，行错误只打印不改变退出码，正常退出恒为 **0**。
> 细节与判据见下文 [REPL](#repl)。

### 超时

默认执行超时 **30 s**（`crates/tl-commands` 的 `DEFAULT_RUN_TIMEOUT_MS`），硬看门狗最迟
**35 s**（30 s + 5 s 宽限）退出。

- `tensorlab run --timeout-ms 300 x.m` / `TENSORLAB_RUN_TIMEOUT_MS=300 tensorlab run x.m`
- 到点后由 CLI 看门狗线程置位 `Engine::interrupt_handle()`，内核在指令边界读该中断标志
  协作式取消；stderr 输出
  `Error (line N): Execution cancelled by user` + `[VM ... ms]`，随后
  `Error: execution timed out after 300 ms`，**退出码 124**。
- **硬超时兜底（mitigation，不是缺陷修复）**：到点后先由内核协作式取消；若
  `timeout + 5 s` 宽限仍未返回（默认 30 s 时即最迟 **35 s**），CLI 看门狗直接打印
  同一条 `timed out` 并以 124 退出。
  - **这条兜底只保证「CLI 不会永久挂死」，不对内核可取消性下任何结论。**
  - **宽限期 5 s 的设计依据（不只是结论）**：2026-12-06 23:50 在与其它成员并发
    跑对照实验时，同一份 `while true; end` 脚本出现过一次 `wall 3045 ms`、
    stderr 只有 `timed out`、**没有** `[VM ... ms]` 的退出——那是当时 2 s 宽限的
    兜底抢在引擎协作式取消之前强杀（兜底误伤）。结论：**兜底宽限期必须大于最坏
    情况下的引擎取消时延，否则兜底会掩盖引擎的真实能力**，故取 5 s；正常路径实测
    0.9–2.6 s 返回，不会误伤。
  - **判据**：stderr 有 `[VM xxx ms]` + `Execution cancelled by user` ⇒ 引擎自取消；
    只有 `timed out`、无 VM 行 ⇒ CLI 兜底生效（若又发生在宽限内即为误伤）。
  - 起因记录（避免以讹传讹）：2026-12-06 23:1x–23:2x 曾观察到脚本只有一条
    `while true; end` 时进程 20 s / 60 s 不退出、单核跑满；后经与 numeric-core-lead
    按同一张复现条件表对齐，确认当时用的是 **target 里内核产物落后于源码的陈旧
    二进制**（同期的 `cargo test` 正在触发 runmat-vm/runmat-core 等重编）。
  - 同一份脚本（`while true; end`，sha256 `AAC1E166…`，CRLF）在当前二进制
    （sha256 `628624677B4D762C55FE7E13AC447E8C74CEAE27543AA678DD664673ABB83E91`，
    mtime 2026-12-06 23:32:50）上重跑：退出 124、wall 0.9–1.5 s、stderr 带
    `Error (line 1): Execution cancelled by user` + `[VM 432–501 ms]`，
    **由引擎自己取消，不是兜底**。因此该挂死**当前不复现**，先前「内核紧凑循环
    不读中断标志」的判断已撤回，按「未定」记录。
  - 由此，`run_times_out_instead_of_hanging` 通过**只能证明「CLI 在超时后确实以
    124 退出」**；它不区分「引擎自取消」与「兜底强杀」，判断内核可取消性要看内核侧
    用例（`tl-kernel` 里 `Engine::run("t","while true; end")` + `interrupt_handle`
    的因果断言，不经过 CLI 兜底）。
- `snapshot` / `resume` 与 `run` 走同一条超时链路（各自 `HardDeadline::arm` +
  `exit_on_timeout`）：同样先协作式取消、再 5 s 硬兜底，超时**退出码 124**。
- 宽限期内被强杀时，尚未 flush 的 stdout 缓冲可能丢失——这类运行本就是超时失败，
  不影响退出码语义。
- REPL 的每一行执行同样有超时与硬超时兜底；超时先按行提示并继续会话，只有内核完全
  不响应中断时才以 124 结束进程。若走到会话正常结束（EOF / `exit`），行超时按
  [REPL 退出码与交互模式](#repl-退出码与交互模式) 的口径记账：非 TTY 会话 ⇒ 退出码 1。 

## `bench` 子命令

```bash
tensorlab bench            # JIT on
tensorlab bench --no-jit   # 解释器-only 基线
tensorlab bench --aot      # 额外测量固定函数的 AOT 重复调用（compile_executable_unit）
```

在同一个 `Engine` 会话内重复执行固定 workload：前 10 次预热（触发 RunMat tiering），
后 5 次取中位数作为 steady-state；结束后打印内核统计
（`jit_compiled` / `interpreter_fallback` / `osr` / `vectorized_regions`）。
输出示例（Windows debug 构建）：

```
workload             cold_ms  steady_ms    tier  speedup
script_loop_5k         1297.0      315.0     JIT     4.12x
function_calls_100     1553.0     1514.0     JIT     1.03x
matmul_300              564.0      378.0     JIT     1.49x
fft_16k                 165.0       74.0     JIT     2.23x
vector_math_100k        292.0      154.0     JIT     1.90x

注：JIT 采用分层编译，前 10 次为预热；steady_ms 取最后 5 次的中位数。
内核统计：executions=77 jit_compiled=30 interpreter_fallback=47 osr=0 vectorized_regions=20400
AOT function calls: 100 × tl_bench_loop(50) = 572.3 ms total, 5.723 ms/call (sum=127500)
```

循环 workload 的上界带 `rand()` 依赖（`n = 5000 + (rand() > 2)`），
避免 MATLAB 侧把常量循环整体折叠掉；两侧使用同一写法。

MATLAB 对比脚本见 [../bench/matlab_bench.m](../bench/matlab_bench.m)，方法与基线见
[../docs/jit-benchmarks.md](jit-benchmarks.md)。

## REPL

```bash
$ tensorlab
TensorLab 0.7.0 (kernel: RunMat 0.6.2) — type 'help' for host commands
>> x = 42
x = 42
>> vars
  NAME           SIZE            BYTES  CLASS
  ------------  ---------------  --------------- 
  x             1x1                  8  double
[VM 12.3 ms]
>>
```

行为：

- 提示符 `>> `
- 输入按行处理：**宿主命令**（`vars` / `clear` / `help` / `figures` / `version`）优先匹配，
  其余交给内核执行（见 [architecture.md](architecture.md) 的路由规则）
- `exit` / `quit` / `exit()` / `quit()` 退出；**stdin EOF（Ctrl+Z / Ctrl+D）也正常退出**
- 某行出错不终止会话，可继续输入
- 空行忽略
- `help <topic>` 由宿主层拦截（内核 0.6.2 无 `help` 内置函数，见 [decisions.md](decisions.md) ADR-008）

### REPL 退出码与交互模式

REPL 的**会话内行为**只有一种：一行出错就打印 `Error ...`（stderr）然后继续。差别只在
**退出码**，而退出码取决于 stdin 是不是终端（`std::io::IsTerminal`）：

| stdin | 会话内出现未捕获错误 | 退出码 | 用途 |
|---|---|---|---|
| 终端（TTY） | 是 | **0** | 人工交互：写错一行不该让会话/脚本视为失败 |
| 终端（TTY） | 否 | 0 | — |
| 管道 / 重定向（非 TTY） | 是 | **1** | CI / 脚本：失败必须能被退出码看见 |
| 管道 / 重定向（非 TTY） | 否 | 0 | — |

- 判据是**行为**不是状态：一行算「未捕获错误」当且仅当该行的执行结果是
  `CommandResult::Report` 且 `report.error.is_some()`，或该行命中超时（协作式取消或硬超时
  兜底）。宿主命令（`vars` / `help` …）与正常回显不算。
- 非 TTY 且出错时，EOF/`exit` 处额外在 stderr 追加一行
  `Error: N REPL line(s) failed in a non-interactive session (stdin is not a terminal); exiting 1`，
  便于把退出码和原因对上。
- 非 TTY 的行超时同样按上面的口径以 **1** 结束（`run` 子命令的超时仍是 124，两者不混用）。
- **没有** `--strict` / `--lenient` 开关：默认口径已覆盖两种场景，加开关会平白扩大 CLI 表面。
- 历史缺陷（2026-12-07 修复，见 `docs/review/2026-12-07-repl-exit-code-and-zero-echo-runtime.md`）：
  修复前非 TTY 会话哪怕有行错误也退出 0，导致管道 / CI 把失败当成功。

### 路由规则

`tl-commands::repl_line` 判定顺序：

1. 空行 → 无输出
2. 以 `help` 开头且后面有主题（非 `commands`）→ 宿主 `help_topic`
3. 行内**不含** `=` / `(` / `;` 且不以 `'` 结尾 → 尝试宿主命令注册表
4. 否则 → 交给内核执行 m 代码

因此 `version` 走宿主命令，而 `version('-release')` 走内核。

## 示例

```bash
# 跑全部验收 demo（应全部退出码 0）
for d in hello_world matrix_ops plot_demo fft_demo solve_demo; do
  tensorlab run demos/$d.m > /dev/null || echo "FAILED: $d"
done

# REPL 单行执行
echo "disp(magic(3))" | tensorlab
```

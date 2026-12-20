# P0-A 门禁原始输出（gates.sh 自动生成）

> 由 `tools/gates.sh` **追加**写入。请**整份回传**给团队，不要删改。
> ⚠ 追加模式：本文件会保留历次运行的全部输出，**底部为最新一次**；
>   每段以 `## ===== 本次运行：<RUN_ID> =====` 分隔，**不是多份不同结果**。
>   判读某次结论时，请只看该 RUN_ID 段内的 stage 与末尾汇总表。
> 机器：Linux 6.18.58.1-microsoft-standard-WSL2 x86_64；时间：2026-12-03 14:15:46 UTC

------------------------------------------------------------
## ===== 本次运行：20261203T141546Z-12238（2026-12-03 14:15:46 UTC）=====

## stage: preflight

```text
== preflight：环境与版本（用于把下面的门禁结果绑定到代码版本）==
系统           Linux 6.18.58.1-microsoft-standard-WSL2 x86_64
运行 ID        20261203T141546Z-12238
rustc -V         rustc 1.100.1 (20ddd0171 2026-11-25)
cargo -V         cargo 1.100.1 (3acc79c0c 2026-11-05)
node -v          bash: line 1: node: command not found
git HEAD         658dfb7
git branch       main
未提交改动数 349
~/.cargo/bin     存在（已前置进 PATH）
该目录 cargo  /root/.cargo/bin/cargo
该目录 rustc  /root/.cargo/bin/rustc
toolchain rustc  /root/.rustup/toolchains/stable-x86_64-unknown-linux-gnu/bin/rustc
```

------------------------------------------------------------
## stage: deps（前置依赖明细——缺失项正是后续 stage FAIL/SKIP 的原因）

```text
== 前置依赖检查（只检查，不安装）==
  [OK]   cargo        cargo 1.100.1 (3acc79c0c 2026-11-05)     (要求：>=1.78（Cargo.lock v4 格式）)
  [OK]   rustc        rustc 1.100.1 (20ddd0171 2026-11-25)     (要求：>=1.78)
  [OK]   rustfmt      rustfmt 1.11.0-stable (20ddd01716 2026-11-25) (要求：随 stable toolchain)
  [MISS] cmake        未找到：bash: line 1: cmake: command not found (要求：hdf5-metno 静态构建需要)
  [MISS] cc           未找到：bash: line 1: cc: command not found (要求：C 编译器（hdf5-metno）)
  [MISS] c++          未找到：bash: line 1: c++: command not found (要求：C++ 编译器)
  [MISS] pkg-config   未找到：bash: line 1: pkg-config: command not found (要求：仅 Linux 桌面端需要)
  [MISS] node         未找到：bash: line 1: node: command not found (要求：>=18（compare / gui 需要）)
  [MISS] webkit2gtk-4.1  未找到  → tl-desktop 会编译失败，请装 libwebkit2gtk-4.1-dev libgtk-3-dev libsoup-3.0-dev librsvg2-dev
  [MISS] browser        未通过 BROWSER 指定 Chrome/Edge 路径（gui 步骤会判 SKIP/FAIL）

缺失项计数：7（缺失不等于门禁失败，但相关 stage 会 FAIL/SKIP）
```

------------------------------------------------------------
## stage: fmt

```text
$ cargo fmt --all -- --check
```
- 退出码：**0** → **PASS**
- 耗时：2s
- 尾部 40 行输出：

```text
```

------------------------------------------------------------
## stage: check

- 判定：**未执行（环境阻断）**——不是通过，也不是失败
- 原因：cargo check 需要 crate 依赖缓存；本机 ~/.cargo/registry 仅 index/（无 cache/），
非 offline 会卡在 Updating crates.io index（实测 120 s 超时 REAL_RC=124），本轮不等待拉包。

------------------------------------------------------------
## stage: layers

- 判定：**未执行（环境阻断）**——不是通过，也不是失败
- 原因：同 check：cargo run -p xtask -- layers 需编译 xtask（依赖 toml crate），无 crate 缓存无法构建。

------------------------------------------------------------
## stage: test

- 判定：**未执行（环境阻断）**——不是通过，也不是失败
- 原因：同 check：cargo test 需编译全部被测 crate，无 crate 缓存；本机亦无 node/MATLAB，compare 输入不全。

------------------------------------------------------------
## stage: compare

- 判定：**未执行（环境阻断）**——不是通过，也不是失败
- 原因：需先 cargo build -p tl-cli 且需 node（本机无 node），无 crate 缓存无法构建。

------------------------------------------------------------
## stage: gui

- 判定：**未执行（环境阻断）**——不是通过，也不是失败
- 原因：需 node ≥18 + Chrome/Edge；本机 node 未安装、无浏览器，BROWSER 未指定。


## 汇总表

| stage | 判定 | 耗时 | 退出码 |
|---|---|---|---|
| deps | INFO | — | — |
| fmt | PASS | 2s | 0 |
| check | BLOCKED | — | — |
| layers | BLOCKED | — | — |
| test | BLOCKED | — | — |
| compare | BLOCKED | — | — |
| gui | BLOCKED | — | — |

> 判定口径：PASS = 退出码 0；FAIL = 退出码非 0（原文见上）；
>   SKIP = 前置缺件未执行（不等于通过）；BLOCKED = 环境阻断、本轮未执行（**不等于通过，也不等于失败**）。
>   INFO = 仅信息（如 deps），不参与 PASS/FAIL。
> 生成时间：2026-12-03 14:15:52 UTC；运行 ID：20261203T141546Z-12238；仓库 HEAD：658dfb7
> 未提交改动数与工具链版本见本次运行的 `stage: preflight`（本文件为追加模式，以上为本次运行）

------------------------------------------------------------
## stage: test

```text
PS> cargo test --workspace -j 2
```
> note: JOBS=2

- 退出码：**101** → **FAIL**
- 耗时：24204s
- 尾部 40 行输出：

```text

running 0 tests

test result: ok. 0 passed; 0 failed; 0 ignored; 0 measured; 0 filtered out; finished in 0.00s


running 14 tests
test help_lists_host_commands ... ok
test unknown_subcommand_fails_loudly ... ok
test missing_script_argument_is_a_usage_error ... ok
test version_prints_banner ... ok
test repl_exits_cleanly_on_stdin_eof ... ok
test repl_evaluates_expressions_and_exits ... ok
test missing_script_file_is_an_error ... ok
test run_with_timeout_flag_still_succeeds_for_fast_scripts ... ok
test repl_survives_an_error_and_keeps_going ... ok
test script_with_runtime_error_exits_one_and_writes_stderr ... ok
test vm_or_jit_tier_is_reported_on_stderr ... ok
test fprintf_output_is_visible_on_stdout ... ok
test run_times_out_instead_of_hanging ... FAILED
test every_demo_script_exits_zero_and_prints ... ok

failures:

---- run_times_out_instead_of_hanging stdout ----

thread 'run_times_out_instead_of_hanging' (3112) panicked at apps\tl-cli\tests\cli.rs:232:5:
杩涚▼鐤戜技鎸傛锛?3.1615544s
note: run with `RUST_BACKTRACE=1` environment variable to display a backtrace


failures:
    run_times_out_instead_of_hanging

test result: FAILED. 13 passed; 1 failed; 0 ignored; 0 measured; 0 filtered out; finished in 14.98s

```

------------------------------------------------------------
## stage: compare

```text
PS> cargo build -p tl-cli; if ($LASTEXITCODE -eq 0) { node tests/toolbox_compare.mjs --no-matlab }
```
> note: 仅跑 TensorLab 侧（无 MATLAB）；用例数见输出，勿手写

- 退出码：**1** → **FAIL**
- 耗时：3925s
- 尾部 40 行输出：

```text
[422/458] tensorlab range ... done
[423/458] tensorlab ttest ... done
[424/458] tensorlab vartest ... done
[425/458] tensorlab zscore ... done
[426/458] tensorlab chi2pdf ... done
[427/458] tensorlab fcdf ... done
[428/458] tensorlab anova1 ... done
[429/458] tensorlab anova2 ... done
[430/458] tensorlab glmfit ... done
[431/458] tensorlab kruskalwallis ... done
[432/458] tensorlab mle ... done
[433/458] tensorlab nlinfit ... done
[434/458] tensorlab base2dec ... done
[435/458] tensorlab dec2base ... done
[436/458] tensorlab count ... done
[437/458] tensorlab findstr ... done
[438/458] tensorlab hex2num ... done
[439/458] tensorlab num2hex ... done
[440/458] tensorlab isstr ... done
[441/458] tensorlab setstr ... done
[442/458] tensorlab regexptranslate ... done
[443/458] tensorlab strmatch ... done
[444/458] tensorlab str2mat ... done
[445/458] tensorlab strvcat ... done
[446/458] tensorlab strread ... done
[447/458] tensorlab extract ... done
[448/458] tensorlab addtodate ... done
[449/458] tensorlab calendar ... done
[450/458] tensorlab date ... done
[451/458] tensorlab eomdate ... done
[452/458] tensorlab lweekdate ... done
[453/458] tensorlab m2xdate ... done
[454/458] tensorlab months ... done
[455/458] tensorlab nweekdate ... done
[456/458] tensorlab quarter ... done
[457/458] tensorlab weeknum ... done
[458/458] tensorlab x2mdate ... done

856 passed, 9 failed, 60 warn, 266 known, 2017 skipped
report -> F:\杞欢寮€鍙慭TensorLab\docs\testing\toolbox-report.md
```

------------------------------------------------------------
## stage: gui

```text
PS> node apps/tl-desktop/ui/tests/gui_smoke.mjs --browser "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe"
```
> note: 真实 index.html + 无头浏览器 + CDP；断言条数见输出

- 退出码：**1** → **FAIL**
- 耗时：1s
- 尾部 40 行输出：

```text
[422/458] tensorlab range ... done
[423/458] tensorlab ttest ... done
[424/458] tensorlab vartest ... done
[425/458] tensorlab zscore ... done
[426/458] tensorlab chi2pdf ... done
[427/458] tensorlab fcdf ... done
[428/458] tensorlab anova1 ... done
[429/458] tensorlab anova2 ... done
[430/458] tensorlab glmfit ... done
[431/458] tensorlab kruskalwallis ... done
[432/458] tensorlab mle ... done
[433/458] tensorlab nlinfit ... done
[434/458] tensorlab base2dec ... done
[435/458] tensorlab dec2base ... done
[436/458] tensorlab count ... done
[437/458] tensorlab findstr ... done
[438/458] tensorlab hex2num ... done
[439/458] tensorlab num2hex ... done
[440/458] tensorlab isstr ... done
[441/458] tensorlab setstr ... done
[442/458] tensorlab regexptranslate ... done
[443/458] tensorlab strmatch ... done
[444/458] tensorlab str2mat ... done
[445/458] tensorlab strvcat ... done
[446/458] tensorlab strread ... done
[447/458] tensorlab extract ... done
[448/458] tensorlab addtodate ... done
[449/458] tensorlab calendar ... done
[450/458] tensorlab date ... done
[451/458] tensorlab eomdate ... done
[452/458] tensorlab lweekdate ... done
[453/458] tensorlab m2xdate ... done
[454/458] tensorlab months ... done
[455/458] tensorlab nweekdate ... done
[456/458] tensorlab quarter ... done
[457/458] tensorlab weeknum ... done
[458/458] tensorlab x2mdate ... done

856 passed, 9 failed, 60 warn, 266 known, 2017 skipped
report -> F:\杞欢寮€鍙慭TensorLab\docs\testing\toolbox-report.md
```


## 汇总表

| stage | 判定 | 耗时 | 退出码 |
|---|---|---|---|
| deps | INFO | — | — |
| fmt | PASS | 1s | 0 |
| check | PASS | 5s | 0 |
| layers | PASS | 7s | 0 |
| test | FAIL | 24204s | 101 |
| compare | FAIL | 3925s | 1 |
| gui | FAIL | 1s | 1 |

> 判定口径：PASS = 退出码 0；FAIL = 退出码非 0（原文见上）；SKIP = 前置缺件未执行（不等于通过）。
> 生成时间：2026-12-03 22:01:04 UTC；运行 ID：20261203T141157Z-12672；仓库 HEAD：（git 不可用，取自 .git/HEAD：ref: refs/heads/main）
> 未提交改动数：n/a（本文件为追加模式，以上为本次运行）


------------------------------------------------------------
## 本次运行：20261203T232440Z-1880（2026-12-03 23:24:40 UTC）
- 阶段参数：-Stage gui；-Jobs 2；-ExcludeDesktop False；-NoMatlab True
- 仓库 HEAD：（git 不可用，取自 .git/HEAD：ref: refs/heads/main）；未提交改动数：n/a


## stage: preflight（环境与版本）

| 项 | 值 |
|---|---|
| 系统 | Microsoft Windows NT 10.0.19045.0 |
| PowerShell | 5.1.19041.6456 |
| 运行 ID | 20261203T232440Z-1880 |
| git HEAD | （git 不可用，取自 .git/HEAD：ref: refs/heads/main） |
| 未提交改动数 | n/a |
| cargo | cargo 1.99.0 (5f94df478 2026-08-27) |
| rustc | rustc 1.99.0 (b940084d7 2026-09-28) |
| node | v22.22.2 |

------------------------------------------------------------
## stage: gui

```text
PS> node apps/tl-desktop/ui/tests/gui_smoke.mjs --browser "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe" --expected-version 0.7.0
```
> note: 真实 index.html + 无头浏览器 + CDP；期望版本 0.7.0（源自 Cargo.toml）；断言条数见输出

- 退出码：**0** → **PASS**
- 耗时：5s
- 尾部 40 行输出：

```text
ok   shipped UI fallback version matches crate version
ok   editor is populated and syntax highlighted
ok   console shows the startup banner
ok   About dialog shows version, kernel and license
ok   Run renders console output, workspace table and SVG figure
ok   figure payload keeps the real exported envelope
ok   figure SVG renders line/stairs/scatter/bar/stem/area from that scene
ok   console REPL submits a host command and refreshes variables
ok   console history recalls the previous command
ok   runtime errors are rendered with the error style
ok   console context menu copies the selected text
ok   Ctrl+L clears the Command Window
ok   clearConsole event empties the console
ok   ribbon exposes four tabs with HOME active and light theme
ok   ribbon tab switch re-renders groups and keeps Run wired
ok   preferences dialog applies the theme and lists settings pages
ok   panel collapse and layout reset work
ok   gutter click toggles a breakpoint and syncs to the backend
ok   debug-paused event highlights the line and enables debug controls
ok   debug state polling surfaces a pause and Stop recovers it
ok   console db commands manage breakpoints without touching the engine

21 passed, 0 failed
```


## 汇总表

| stage | 判定 | 耗时 | 退出码 |
|---|---|---|---|
| gui | PASS | 5s | 0 |

> 判定口径：PASS = 退出码 0；FAIL = 退出码非 0（原文见上）；SKIP = 前置缺件未执行（不等于通过）。
> 生成时间：2026-12-03 23:24:46 UTC；运行 ID：20261203T232440Z-1880；仓库 HEAD：（git 不可用，取自 .git/HEAD：ref: refs/heads/main）
> 未提交改动数：n/a（本文件为追加模式，以上为本次运行）


------------------------------------------------------------
## 本次运行：20261204T105313Z-1816（2026-12-04 10:53:13 UTC）
- 阶段参数：-Stage all；-Jobs 2；-ExcludeDesktop False；-NoMatlab True
- 仓库 HEAD：（git 不可用，取自 .git/HEAD：ref: refs/heads/main）；未提交改动数：n/a


## stage: preflight（环境与版本）

| 项 | 值 |
|---|---|
| 系统 | Microsoft Windows NT 10.0.19045.0 |
| PowerShell | 5.1.19041.6456 |
| 运行 ID | 20261204T105313Z-1816 |
| git HEAD | （git 不可用，取自 .git/HEAD：ref: refs/heads/main） |
| 未提交改动数 | n/a |
| cargo | cargo 1.99.0 (5f94df478 2026-08-27) |
| rustc | rustc 1.99.0 (b940084d7 2026-09-28) |
| node | v22.22.2 |


## stage: deps（前置依赖明细——缺失项正是后续 stage FAIL/SKIP 的原因）

| 检查项 | 结果 | 实际 | 要求 |
|---|---|---|---|
| cargo | 找到 | cargo 1.99.0 (5f94df478 2026-08-27) | >=1.78（Cargo.lock v4 格式） |
| rustc | 找到 | rustc 1.99.0 (b940084d7 2026-09-28) | >=1.78 |
| rustfmt | 找到 | rustfmt 1.10.0-stable (b940084d7e 2026-09-28) | 随 stable toolchain |
| cmake | 找到 | cmake version 3.31.0-rc1 | hdf5-metno 静态构建需要 |
| cc(cl) | 找到 | （该命令无版本开关，仅确认存在） | MSVC C/C++ 编译器 |
| node | 找到 | v22.22.2 | >=18（compare / gui 需要） |
| browser | 找到 | C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe | gui 步骤需要 |

> 缺失项计数：0（缺失 ≠ 门禁失败，但相关 stage 会 FAIL/SKIP）

------------------------------------------------------------
## stage: fmt

```text
PS> cargo fmt --all -- --check
```

- 退出码：**0** → **PASS**
- 耗时：1s
- 尾部 40 行输出：

```text
（无输出）
```

------------------------------------------------------------
## stage: check

```text
PS> cargo check --workspace
```

- 退出码：**0** → **PASS**
- 耗时：106s
- 尾部 40 行输出：

```text
（无输出）
```


------------------------------------------------------------
## 本次运行：20261204T105536Z-13888（2026-12-04 10:55:36 UTC）
- 阶段参数：-Stage all；-Jobs 2；-ExcludeDesktop False；-NoMatlab True
- 仓库 HEAD：（git 不可用，取自 .git/HEAD：ref: refs/heads/main）；未提交改动数：n/a


## stage: preflight（环境与版本）

| 项 | 值 |
|---|---|
| 系统 | Microsoft Windows NT 10.0.19045.0 |
| PowerShell | 5.1.19041.6456 |
| 运行 ID | 20261204T105536Z-13888 |
| git HEAD | （git 不可用，取自 .git/HEAD：ref: refs/heads/main） |
| 未提交改动数 | n/a |
| cargo | cargo 1.99.0 (5f94df478 2026-08-27) |
| rustc | rustc 1.99.0 (b940084d7 2026-09-28) |
| node | v22.22.2 |


## stage: deps（前置依赖明细——缺失项正是后续 stage FAIL/SKIP 的原因）

| 检查项 | 结果 | 实际 | 要求 |
|---|---|---|---|
| cargo | 找到 | cargo 1.99.0 (5f94df478 2026-08-27) | >=1.78（Cargo.lock v4 格式） |
| rustc | 找到 | rustc 1.99.0 (b940084d7 2026-09-28) | >=1.78 |
| rustfmt | 找到 | rustfmt 1.10.0-stable (b940084d7e 2026-09-28) | 随 stable toolchain |
| cmake | 找到 | cmake version 3.31.0-rc1 | hdf5-metno 静态构建需要 |
| cc(cl) | 找到 | （该命令无版本开关，仅确认存在） | MSVC C/C++ 编译器 |
| node | 找到 | v22.22.2 | >=18（compare / gui 需要） |
| browser | 找到 | C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe | gui 步骤需要 |

> 缺失项计数：0（缺失 ≠ 门禁失败，但相关 stage 会 FAIL/SKIP）

------------------------------------------------------------
## stage: fmt

```text
PS> cargo fmt --all -- --check
```

- 退出码：**0** → **PASS**
- 耗时：0s
- 尾部 40 行输出：

```text
（无输出）
```

------------------------------------------------------------
## stage: check

```text
PS> cargo check --workspace
```

- 退出码：**0** → **PASS**
- 耗时：8s
- 尾部 40 行输出：

```text
（无输出）
```

------------------------------------------------------------
## stage: layers

```text
PS> cargo run -p xtask -- layers
```
> note: 期望含「13 manifests, 54 dependency edges checked」与「layering invariants hold」；边数≠54 说明依赖已变，需与 docs/facts.md 对账

- 退出码：**0** → **PASS**
- 耗时：3s
- 尾部 40 行输出：

```text
xtask layers: OK (13 manifests, 54 dependency edges checked)
  crates: tl-cli, tl-commands, tl-desktop, tl-interpreter, tl-jit, tl-kernel, tl-linalg, tl-mcp-server, tl-mesh, tl-mex, tl-parser, tl-toolbox, tl-types
  layering invariants hold
```


------------------------------------------------------------
## 本次运行：20261204T123359Z-2768（2026-12-04 12:33:59 UTC）
- 阶段参数：-Stage all；-Jobs 2；-ExcludeDesktop False；-NoMatlab True
- 仓库 HEAD：（git 不可用，取自 .git/HEAD：ref: refs/heads/main）；未提交改动数：n/a


## stage: preflight（环境与版本）

| 项 | 值 |
|---|---|
| 系统 | Microsoft Windows NT 10.0.19045.0 |
| PowerShell | 5.1.19041.6456 |
| 运行 ID | 20261204T123359Z-2768 |
| git HEAD | （git 不可用，取自 .git/HEAD：ref: refs/heads/main） |
| 未提交改动数 | n/a |
| cargo | cargo 1.99.0 (5f94df478 2026-08-27) |
| rustc | rustc 1.99.0 (b940084d7 2026-09-28) |
| node | v22.23.4 |


## stage: deps（前置依赖明细——缺失项正是后续 stage FAIL/SKIP 的原因）

| 检查项 | 结果 | 实际 | 要求 |
|---|---|---|---|
| cargo | 找到 | cargo 1.99.0 (5f94df478 2026-08-27) | >=1.78（Cargo.lock v4 格式） |
| rustc | 找到 | rustc 1.99.0 (b940084d7 2026-09-28) | >=1.78 |
| rustfmt | 找到 | rustfmt 1.10.0-stable (b940084d7e 2026-09-28) | 随 stable toolchain |
| cmake | 找到 | cmake version 3.31.0-rc1 | hdf5-metno 静态构建需要 |
| cc(cl) | 找到 | （该命令无版本开关，仅确认存在） | MSVC C/C++ 编译器 |
| node | 找到 | v22.23.4 | >=18（compare / gui 需要） |
| browser | 找到 | C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe | gui 步骤需要 |

> 缺失项计数：0（缺失 ≠ 门禁失败，但相关 stage 会 FAIL/SKIP）

------------------------------------------------------------
## stage: fmt

```text
PS> cargo fmt --all -- --check
```

- 退出码：**0** → **PASS**
- 耗时：2s
- 尾部 40 行输出：

```text
（无输出）
```

------------------------------------------------------------
## stage: check

```text
PS> cargo check --workspace
```

- 退出码：**0** → **PASS**
- 耗时：169s
- 尾部 40 行输出：

```text
（无输出）
```

------------------------------------------------------------
## stage: layers

```text
PS> cargo run -p xtask -- layers
```
> note: 期望含「13 manifests, 54 dependency edges checked」与「layering invariants hold」；边数≠54 说明依赖已变，需与 docs/facts.md 对账

- 退出码：**0** → **PASS**
- 耗时：11s
- 尾部 40 行输出：

```text
xtask layers: OK (13 manifests, 54 dependency edges checked)
  crates: tl-cli, tl-commands, tl-desktop, tl-interpreter, tl-jit, tl-kernel, tl-linalg, tl-mcp-server, tl-mesh, tl-mex, tl-parser, tl-toolbox, tl-types
  layering invariants hold
```



------------------------------------------------------------
## ERRATA（2026-12-07 13:3x，platform-eng-lead 追加｜**这不是一次运行，勿当作 raw 段落**）

- **本文件中所有 `整体退出码 = 0` 的运行段，若其汇总表里出现 `BLOCKED` 或 `SKIP`，该 `0` 不代表通过。**
  原因：旧退出逻辑只匹配 `*|FAIL|*`（`tools/gates.sh` L403-409；旧 `tools/gates.ps1` 同构），
  `BLOCKED`、`SKIP` 因此被算成"非失败" => rc=0。**未执行的检查不能算通过。**
- **具体受影响段**：`20261203T141546Z-12238`（2026-12-03 14:15:46 UTC）—— `check` / `layers` / `test` / `compare` / `gui`
  共 **五个 BLOCKED**，该轮 rc=0 属机制缺陷。**该轮结论未被污染**：引用它的 `2026-12-03-现状分析与下一步规划-v3.1.md`
  明确写「唯一可对外说绿的只有 fmt，其余 5 阶段全部环境阻断」，未把 rc=0 当通过；
  但这只说明"作者读得仔细"，**不是机制保证**。
- **判定口径（现行）**：`SKIP` 与任何未知判定值（含历史的 `BLOCKED`）一律 => 整体 **INCONCLUSIVE（rc=3）**；
  `FAIL` => rc=1；构建被构建闸拒绝 => rc=4；只有 `0 FAIL / 0 SKIP / 0 INCONCLUSIVE` 且至少 1 PASS 才是 PASS。
- 反向索引与逐条处置见 `docs/review/2026-12-07-gates-raw-errata.md`；语义说明见 `docs/testing/gates-semantics.md`。
- **注意**：本文件由 `tools/gates.sh`（Linux/WSL）追加写入，而 **`tools/gates.sh` 的退出码缺陷尚未修复**
  （登记为 `docs/gaps.md` K-GATE-1），因此**在本文件里读到新的 rc=0 段时仍需按上面口径复核**，直到 K-GATE-1 关闭。
------------------------------------------------------------
## 本次运行：20261210T200223Z-14348（2026-12-10 20:02:23 UTC）
- 阶段参数：-Stage deps；-Jobs 1；-TestJobs 0；test 有效并发=1；-ExcludeDesktop False；-NoMatlab True
- 仓库 HEAD：64ac33b；未提交改动数：456


## stage: preflight（环境与版本）

| 项 | 值 |
|---|---|
| 系统 | Microsoft Windows NT 10.0.19045.0 |
| PowerShell | 5.1.19041.6456 |
| 运行 ID | 20261210T200223Z-14348 |
| git HEAD | 64ac33b |
| 未提交改动数 | 456 |
| 环境补救 | git => D:\Program Files\Git\cmd\git.exe；cargo => C:\Users\admin\.cargo\bin\cargo.exe |
| git 路径 | `D:\Program Files\Git\cmd\git.exe` |
| cargo 路径 | `C:\Users\admin\.cargo\bin\cargo.exe` |
| rustc 路径 | `C:\Users\admin\.cargo\bin\rustc.exe` |
| node 路径 | `F:\Program Files\WorkSwarm\resources\backend\runtime\node-runtime\node.exe` |
| cargo | cargo 1.99.0 (5f94df478 2026-08-27) |
| rustc | rustc 1.99.0 (b940084d7 2026-09-28) |
| node | v22.13.0 |


## stage: deps（前置依赖明细——缺失项正是后续 stage FAIL/SKIP 的原因）

| 检查项 | 结果 | 实际 | 要求 |
|---|---|---|---|
| cargo | 找到 | cargo 1.99.0 (5f94df478 2026-08-27) | >=1.78（Cargo.lock v4 格式） |
| rustc | 找到 | rustc 1.99.0 (b940084d7 2026-09-28) | >=1.78 |
| rustfmt | 找到 | rustfmt 1.10.0-stable (b940084d7e 2026-09-28) | 随 stable toolchain |
| cmake | 找到 | cmake version 3.31.0-rc1 | hdf5-metno 静态构建需要 |
| cc(cl) | 缺失 | 未找到 | MSVC C/C++ 编译器 |
| node | 找到 | v22.13.0 | >=18（compare / gui 需要） |
| browser | 找到 | C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe | gui 步骤需要 |

> 缺失项计数：1（缺失 ≠ 门禁失败，但相关 stage 会 FAIL/SKIP）


## 汇总表

| stage | 判定 | 耗时 | 退出码 |
|---|---|---|---|
| deps | INFO | — | — |

### 结论计数（**SKIP 是一等列，不是脚注**）

| 结论 | PASS | FAIL | SKIP | INCONCLUSIVE | INFO | 整体退出码 |
|---|---:|---:|---:|---:|---:|---:|
| **INCONCLUSIVE** | 0 | 0 | 0 | 0 | 1 | 3 |

> [STOP] **本次整体结论 = INCONCLUSIVE，不是通过**：SKIP **0** 个、INCONCLUSIVE **0** 个。
> 「0 FAIL / n SKIP」**不等于绿** —— 未执行的检查不能算通过，也不能算失败，只能是未定。
> 要拿到 PASS，必须让这些 stage 真正跑起来（补前置件），或由人显式裁掉并留痕。



> 判定口径：PASS = 退出码 0；FAIL = 退出码非 0（原文见上）；**SKIP = 前置缺件未执行 => 整体降级为 INCONCLUSIVE（rc=3）**。
> 即：**SKIP 一律不得等同于通过**；`0 FAIL` 只有在 `0 SKIP` 时才等于通过。
> 生成时间：2026-12-10 20:02:28 UTC；运行 ID：20261210T200223Z-14348；仓库 HEAD：64ac33b
> 未提交改动数：456（本文件为追加模式，以上为本次运行）


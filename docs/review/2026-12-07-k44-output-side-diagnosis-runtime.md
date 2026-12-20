# K44 输出侧诊断（只读）：`[x,y,z] = f2()` 为什么不报错？——**实测：它会报错**

> 归属：**只读诊断**（未改任何代码、未编译）。委托人：team-leader（2026-12-07 06:55 指令 ③）。
> 执行者：runtime-lead（L3–L5）｜时间：2026-12-07 09:50–10:10
> 目的：为 numeric-core-lead 的 `TL-FIX-ARITY-K44` 输出侧提供「检查为何看起来没生效」的定位。

---

## 1. 结论（先说结果）

**输出侧检查存在且真实生效。** 在 4 个二进制 × 6 种调用形态下，`[x,y,z] = f2()`（声明 2 输出、请求 3）**全部被拒绝**，错误为：

```
Error (line N): semantic function f2 expected 2 outputs, got 3      (exit=1)
```

任务描述里的「TL 当前静默返回」**在 `tl run` 路径不可复现**。发现两种会让探针「看起来静默」的采集方式，见 §4——**最可能是 04:27 那次判定的来源**。

---

## 2. 调用链（检查在哪、谁调用它）

| 步骤 | 位置 | 作用 |
|---|---|---|
| ① 编译 | `runmat-vm/src/compiler/core.rs:1420-1434` | `compile_mir_call_for_multi_assign`：要求 `call.requested_outputs` 与多赋值目标数一致，否则 `IDENT_MIR_MULTI_ASSIGN_OUTPUT_COUNT_MISMATCH` |
| ② 运行期取输出数 | `runmat-vm/src/interpreter/dispatch/calls.rs:528-541` | `CallableDescriptor::resolved(identity, args, out_count, …)` → `execute_callable_descriptor` |
| ③ 描述符分发 | `runmat-runtime/src/call/descriptor.rs:592-613` | `execute_callable_descriptor` → `execute_resolved_callable` → `try_call_semantic_function`（`user_functions.rs:401-409`） |
| ④ 语义函数执行 | `runmat-vm/src/interpreter/runner.rs:196-263` | `invoke_semantic_function_value_with_input_residency_inner` |
| ⑤ **输出上限检查** | `runmat-vm/src/interpreter/runner.rs:351-356` → `runmat-runtime/src/call/function_abi.rs:120-134` | `collect_function_outputs(..., requested_outputs)`；`requested_outputs > fixed_outputs.len() && varargout.is_none()` → `semantic_error("TooManyOutputs", …)` |
| ⑥ 二道防线 | `runmat-vm/src/interpreter/dispatch/mod.rs:784-786` → `runmat-vm/src/ops/arrays.rs:267-295` | `Instr::Unpack(out_count)`：`OutputList` 长度不足或单值多取 → `mex("TooManyOutputs", …)` |

**回答 leader 的问题**：`collect_function_outputs()` **被调用了**（`runner.rs:351`），`requested_outputs` **确实是 3**（错误消息里的 "got 3" 即其值），所以不是「没调用」也不是「被 nargout 截断」，而是一直在生产上生效。

---

## 3. 复现矩阵（全部实测）

二进制（均已固化到 `.tmp/k44diag/`，sha256 见 §6）：

| 形态 | 探针 | 结果 |
|---|---|---|
| 脚本 + 脚本内局部函数 | `p_out3.m` | **REJECTED** `semantic function f2 expected 2 outputs, got 3`，exit=1 |
| 脚本 + 独立函数文件 | `p_file3.m` | **REJECTED** `semantic function f2file expected 2 outputs, got 3`，exit=1 |
| 脚本 → 函数文件 → 其局部函数 | `p_a_run.m` → `p_a_entry.m` | **REJECTED** `semantic function f2loc expected 2 outputs, got 3`，exit=1 |
| 嵌套函数 | `p_n_run.m` → `p_n_entry.m` | **REJECTED** `semantic function f2nested expected 2 outputs, got 3`，exit=1 |
| 函数句柄 `h=@f2file; [x,y,z]=h()` | `p_bcd.m` | **REJECTED** `RunMat:TooManyOutputs` |
| `feval('f2file')` / `eval('[x,y,z]=f2file();')` | `p_bcd.m` | **REJECTED** `RunMat:TooManyOutputs` |
| 匿名函数 `f=@(x)x+1; [a,b]=f(1)` | `p_anon_builtin.m` | **REJECTED** `semantic function anonymous#8 expected 1 outputs, got 2` |
| 内置 `[a,b,c]=sin(1)` / `[a,b]=sqrt(4)` | `p_anon_builtin.m` | **REJECTED** `Requested 3 outputs but call produced a single output value` |
| `deal` 输入输出不匹配（两个方向） | `p_deal.m` | **REJECTED** `RunMat:deal:InputOutputCountMismatch` |

二进制覆盖：`4D49D626…0600`（K2-after）、`598A62A1…`（主 debug）、`AC7FF940…AEB97`（pre-K2）、`26200165…40D8`（11-23 旧版）——**四个版本行为一致**。

---

## 4. 两种「看起来静默」的采集陷阱（重点给 numeric）

### 4.1 `tl run` 一个「函数文件」= 只定义、不执行（exit=0，无输出）

探针 `p_silent_fn.m` 主体是 `function p_silent_fn()`，把 `[x,y,z]=f2loc()` 写在函数体内：

```
tl-k2after.exe run .tmp\k44diag\p_silent_fn.m
exit=0
（stdout 只有 "[VM 132.0 ms]"）
```

**函数根本没被调用**，所以既无输出也无错误。若 04:27 探针把调用写进函数体、又用 `tl run` 起，就会得到「ACCEPTED / 静默」的假阴性。

### 4.2 REPL（stdin 管道）路径：**报错但退出码 = 0**

```
echo "[x,y,z] = f2file()" | tl-k2after.exe
>> x = 0
   y = 0
   z = 0
Error (line 1): semantic function f2file expected 2 outputs, got 3
REPL exit = 0
```

错误**确实打印了**，但进程 **exit code 为 0**；且先打印了 `x = 0 / y = 0 / z = 0`。若判定逻辑只看 exit code（或只看 stdout 前几行、把 stderr 丢了），就会记成「接受并返回了 0」。
`x/y/z = 0` 的来源未定论（候选：`runner.rs:348` 对缺失 output slot 用 `unwrap_or(Value::Num(0.0))` 填充；或 REPL 的变量回显），**这一点是观察，不是结论**，需要 numeric 用 REPL 探针自证。

---

## 5. 给 numeric 的建议（不改代码的前提）

1. **先撤回/改写「输出侧静默返回」这一条证据口径**：它在本机 4 个二进制上都不可复现；若确实存在输出侧缺口，请给出「可复现命令 + 调用形态（脚本/函数文件/REPL/desktop）+ 判定依据（exit code / stdout / stderr）」三要素。
2. 若 04:27 探针用的是函数文件 + `tl run`（§4.1）或 REPL + exit code（§4.2），则结论应改为「**输出侧无缺陷**，是探针形态/判定口径问题」。
3. **输入侧（少传不报错）不受本报告影响**——那条已由 `function_abi.rs:85-98` 缺失 `required-but-missing` 分支实证，仍然成立。
4. 若要做输出侧 canary，建议直接用 **脚本顶层** `[x,y,z]=f2()`（本报告 §3 形态 1），它稳定报错，适合做防回归断言。

---

## 6. 证据文件与指纹

| 文件 | 说明 |
|---|---|
| `.tmp/k44diag/tl-k2after.exe` | K2-after 副本，sha256 `4D49D626D3E5C24A0F99F6729307EDC1A95C5504226108FD4F56AA5D7FB50600`，180,836,352 B |
| `.tmp/k44diag/p_out3.m` / `p_file3.m` / `p_a_entry.m` + `p_a_run.m` / `p_n_entry.m` + `p_n_run.m` / `p_bcd.m` / `p_deal.m` / `p_anon_builtin.m` | §3 各形态探针 |
| `.tmp/k44diag/p_silent_fn.m` | §4.1 函数文件不执行 |
| `.tmp/k44diag/f2file.m` | 独立函数文件被调方 |
| 其它二进制 sha | 主 debug `598A62A1…`（`target/artifacts/tensorlab-598a62a1-20261207-034740.exe`）、pre-K2 `AC7FF940…AEB97`、旧版 `26200165612861978B2FC27763677F279C68360B717DA930B40F9DA32CDC40D8` |

**未做**：未改任何 `.rs`/`.m`、未改用例、未编译、未动 runner。

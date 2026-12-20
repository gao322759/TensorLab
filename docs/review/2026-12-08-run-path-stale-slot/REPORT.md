# TL-L5-RUN-PATH-STALE-SLOT 验收报告（run 路径失败时回显取到未同步槽）

- 单号：`TL-L5-RUN-PATH-STALE-SLOT`
- 执行者：runtime-lead
- 日期：2026-12-08
- 结论一句话：**缺陷在现役 exe（`2A1078CE`，19:58:23）上不复现；它由 2026-12-07 20:18:16 的 `runner.rs` 改动修掉，不是本轮修复，本轮我未改一字节。**

---

## 1. 单里给的最小复现在 R2026a 上不成立（先纠正前提）

单里写的最小复现是 `x = 1` ⏎ `y = error('boom')`。**R2026a 不接受这个形态**：

```
错误使用 error
输出参数太多。
出错 s1_const_then_fail (第 2 行)
y = error('boom')
    ^^^^^^^^^^^^^
```

即 `error` 没有输出参数，"`y = error(...)`" 本身在 MATLAB 里就是**另一个错误**（Too many output arguments），而不是 `boom`。
所以本报告把用例拆成两族，两族都测：

- **s 族（单里给的形态）**：`y = error('boom')`、`b = error('boom')`、`c = error('boom')` —— TL 接受，MATLAB 不接受。仅作 TL 侧行为取证，**不作为真值判据**。
- **t 族（MATLAB 有效形态）**：`error('boom')` 语句形式、以及 `y = nosuchfn_zz(2)`（赋值失败的未知函数）—— **真值以此族为准**。

真值采集：`run_matlab_psi.ps1`（PSI + BaseStream 字节级，**exit code 这次采到了**），`-batch "run('<case>.m')"`，每格独立 .m，串行单实例。

---

## 2. MATLAB R2026a 真值（唯一期望来源）

版本回执：`@MATLAB_VER 26.1.0.3203278 (R2026a)`。

| case | 脚本（原文） | exit | stdout 原文（CR/LF 标记） | stdout B / sha256 |
|---|---|---|---|---|
| s1 | `x = 1` / `y = error('boom')` | 1 | `<CR><LF>x =<CR><LF><CR><LF>     1<CR><LF><CR><LF>` | 19 / `F726128F…86476D` |
| s2 | `a = 1+2` / `b = error('boom')` | 1 | `<CR><LF>a =<CR><LF><CR><LF>     3<CR><LF><CR><LF>` | 19 / `C8B2F765…DA1FC8` |
| s3 | `z = 42;` / `w = error('boom')` | 1 | （空） | 0 / `E3B0C442…B855` |
| s4 | `[a,b] = deal(1,2)` / `c = error('boom')` | 1 | `<CR><LF>a =<CR><LF><CR><LF>     1<CR><LF><CR><LF><CR><LF>b =<CR><LF><CR><LF>     2<CR><LF><CR><LF>` | 38 / `0ECC1635…BB25C9` |
| s5 | `x = 1` / `y = 1+2` / `[a,b] = deal(1,2)` / `z = 42;` | 0 | 四段回显，共 76 B | 76 / `E1F3667A…AA4008` |
| t1 | `x = 1` / `error('boom')` | 1 | `<CR><LF>x =<CR><LF><CR><LF>     1<CR><LF><CR><LF>` | 19 / `F726128F…86476D` |
| t2 | `a = 1+2` / `error('boom')` | 1 | `<CR><LF>a =<CR><LF><CR><LF>     3<CR><LF><CR><LF>` | 19 / `C8B2F765…DA1FC8` |
| t3 | `z = 42;` / `error('boom')` | 1 | （空） | 0 / `E3B0C442…B855` |
| t4 | `[a,b] = deal(1,2)` / `error('boom')` | 1 | 同 s4 | 38 / `0ECC1635…BB25C9` |
| t5 | `x = 1` / `y = nosuchfn_zz(2)` | 1 | `<CR><LF>x =<CR><LF><CR><LF>     1<CR><LF><CR><LF>` | 19 / `F726128F…86476D` |
| u1 | `try / x = 1 / error('boom') / catch / end / who` | 0 | `x = 1` 回显 + `您的变量为:` + `x` | 48 / `666AC810…751C2` |

**MATLAB 侧的判据结论**：错误发生**之前**已成功的语句，其值确实回显（块式 `x =` + 空行 + 右对齐 `     1`）；错误语句本身无回显；带分号的语句无回显；**且变量在 base workspace 里保留**（u1：`who` 列出 `x`）。

原始字节：`MATLAB_<case>.std{out,err}.bin`；汇总 `matlab_run_path_truth.tsv`（两个 tsv 因两次采集同名被覆盖过一次，当前文件只含后一批；前一批的 sha256 已在上表与本报告正文固化，字节文件 `MATLAB_s*.bin` / `MATLAB_t1..t5*.bin` 均在）。

---

## 3. TL 改前/改后双向实测（同 10 格，脚本原文一致）

- 单里点名的 exe：`tensorlab-k44-e274fd2d-20261207-112909.exe` / `E274FD2D280F46E29DA3DE479EA747945B21A3DD56C3CC4B919DB8391EF54C12` / 181,098,496 B / 2026-12-07 11:29:09
- 现役 exe：`tensorlab-index-overrun-2a1078ce-20261208-195823.exe` / `2A1078CEA45ABBC97090BF07CE96CDE856D053E8FCE24152BF552E6F86E9B61F` / 180,771,328 B / 2026-12-08 19:58:23

| case | `E274FD2D`（11:29） | `2A1078CE`（19:58） | 判定 |
|---|---|---|---|
| s1 `x = 1` → 失败 | `x = 0<LF>`（**错值**） | `x = 1<LF>` | fixed |
| s2 `a = 1+2` → 失败 | `a = 0<LF>` | `a = 3<LF>` | fixed |
| s3 `z = 42;` → 失败 | `0<LF>`（**裸值，连变量名都没了**） | （空） | fixed |
| s4 `[a,b]=deal(1,2)` → 失败 | `a = 0<LF>b = 0<LF>` | `a = 1<LF>b = 2<LF>` | fixed |
| s5 全成功 | （空，0 B） | （空，0 B） | unchanged（**两边都不回显，见 §6-①**) |
| t1 / t2 / t4 | `x = 0` / `a = 0` / `a = 0,b = 0` | `x = 1` / `a = 3` / `a = 1,b = 2` | fixed |
| t3 `z = 42;` | （空） | （空） | unchanged |
| t5 `y = nosuchfn_zz(2)` | `x = 0<LF>` | `x = 1<LF>` | fixed |

原始字节：`TL_before_2a1078ce_<case>.std{out,err}.bin`、`TL_cited_E274FD2D_<case>.std{out,err}.bin`，汇总 `tl_run_path_before_2a1078ce.tsv` / `tl_run_path_cited_E274FD2D.tsv`。

**按单的验收要求（4 组场景 × 类型覆盖）逐条对账**：

| 验收项 | 覆盖 | 结果 |
|---|---|---|
| ① 单赋值后失败 | s1 / t1（常量 `x = 1`） | 现役回显真实值，PASS |
| ② 多赋值一条成功一条失败 | s2 / t2（表达式 `a = 1+2`）、t5（未知函数赋值失败） | PASS |
| ③ 成功语句带分号后失败 | s3 / t3（`z = 42;`） | 无回显，与 MATLAB 同（`E274FD2D` 的裸 `0` 已消失） |
| ④ 全部成功（回归） | s5（常量 + 表达式 + 多输出 + 分号四条） | 与改前逐字节相同 |
| 多输出 `[a,b] = deal(1,2)` | s4 / t4 | PASS（`a = 1` / `b = 2`） |

---

## 4. 修复落点：夹逼 + 二分，把窗口夹到一次改动

### 4.1 二分（新增，回答"修在哪一批"）

| exe | 构建时间 | 相对两个候选文件的 mtime | s1 | s3 | s4 |
|---|---|---|---|---|---|
| `E274FD2D` | 12-07 11:29:09 | 早于两个文件 | `x = 0` | 裸 `0` | `a=0,b=0` |
| `A9E30D42` | 12-07 18:23:54 | **晚于 `run.rs` 14:21:55**、早于 `runner.rs` 20:18:16 | `x = 0`（**仍错**） | 空（裸 `0` 已消失） | `a=0,b=0`（**仍错**） |
| `614F2B43` | 12-07 21:11:12 | **晚于两个文件** | `x = 1` | 空 | `a=1,b=2` |
| `2A1078CE` | 12-08 19:58:23 | 晚于两个文件 | `x = 1` | 空 | `a=1,b=2` |

**结论**：`run.rs`（14:21:55）那次改动只消掉了"裸 `0`"这条副产物，**没有修好错值**；**错值是被 `runner.rs`（20:18:16）那次改动修掉的**。窗口由此夹死到一次文件改动。

### 4.2 代码原文（三处，逐字）

**(A) `third_party\runmat\runmat-vm\src\interpreter\runner.rs:712-718`**

```rust
    // F1 (TL-L5-RUN-PATH-STALE-SLOT): the interpreter loop lives inside an inner async scope so
    // that the workspace can be synchronised on the FAILURE path as well (see the matching
    // `Ok(())` / `.await` / `outcome?` at the end of this function). Before this change the
    // session only received the written values when execution succeeded, so a failing statement
    // made already-completed assignments read back as the `Value::Num(0.0)` placeholder.
    // The wrapped body is intentionally left at its original indentation to keep the diff small.
    let outcome: VmResult<()> = async {
```

**(B) 同文件 `runner.rs:1141-1147`**

```rust
        Ok(())
    }
    .await;
    sync_initial_vars(initial_vars, &vars);
    outcome?;
    Ok(InterpreterOutcome::Completed(vars))
}
```

（`sync_initial_vars` 定义在 `runner.rs:59-62`：`initial.clear(); initial.extend_from_slice(vars);` —— **写入发生在 `outcome?` 传播错误之前**，这是本缺陷的实质修复点。）

**(C) `third_party\runmat\runmat-core\src\session\run.rs:1546-1552`**

```rust
        runmat_vm::interpret_with_vars_in_context(
            bytecode,
            &mut self.variable_array,
            Some(source_name.as_str()),
            self.runtime_context.clone(),
        )
        .await
```

session 直接把 `&mut self.variable_array` 交给 VM，因此 (B) 的写回就地生效。

### 4.3 文件指纹（**行数只认口径 B**）

| 文件 | bytes | mtime | sha256 | 行数(口径B) | 口径A(Get-Content) | LF | CR |
|---|---|---|---|---|---|---|---|
| `runner.rs` | 92,170 | 2026-12-07 20:18:16.560 | `22C529FBBDF8B614EAE429E97196881DB5C4BE32035406890EAB07F213119C6A` | **2258** | 2258 | 2258 | 0 |
| `run.rs` | 94,099 | 2026-12-07 14:21:55.423 | `E241508DCF025531B90EDE32538F1A13C89FE902343736CBF82CF34C9F742B9D` | **2256** | 2256 | 2256 | 0 |
| （对照）`indexing.rs` | 44,971 | 2026-12-08 19:31:20.210 | `CCC9580365333ECEB4E91174274AA51B30FDC75F176C796575877B44C2520FCE` | **1135** | **1126** | 1135 | 0 |

**口径差异实测**：`indexing.rs` 口径 A（`Get-Content`）少 9 行，与你今天实测一致 —— 该文件含中文注释，PS 5.1 按 ANSI 解码 UTF-8 无 BOM 会把部分换行吞掉。**`runner.rs`/`run.rs` 两文件当前 ASCII-only（CR=0），两种口径恰好相同，但报告仍以口径 B 为准。**

**Leader 上一轮说"三个文件"** —— 三处代码落在**两个**文件里（`runner.rs` 两处、`run.rs` 一处），没有第三个文件。若你指的是别的文件，请指出，我补。

### 4.4 这几行确实进了 `2A1078CE` 的链条

1. `runner.rs` mtime **12-07 20:18:16.560**、`run.rs` mtime **12-07 14:21:55.423**，两者都**早于** `2A1078CE` 的构建（19:58:23）约一天。
2. 构建之后两个文件再未变动：今天 20:41 复核 sha 仍为 `22C529FB…119C6A` / `E241508D…742B9D`（与 12-07 的 mtime 一致，无重写）。
3. 行为面独立佐证：`614F2B43`（12-07 21:11，两文件之后）已正确，`A9E30D42`（12-07 18:23，仅 `run.rs` 之后）仍错 —— 与 (B) 是修复点的判断一致。

### 4.5 修复来源（谁 / 哪一批）

**修复作者未定位。** 依据与限度：

- 仓库有 `.git`，但**本机 PATH 与常见安装位均无 `git.exe`**（已逐路径核：`Program Files`、`Program Files (x86)`、`LocalAppData\Programs`、`scoop`），拿不到提交历史与作者。
- 能定位的是**时间与落点**：2026-12-07 20:18:16 的 `runner.rs` 改动，且该改动自带注释把归属写成 `F1 (TL-L5-RUN-PATH-STALE-SLOT)` —— 本单在 12-07 19:37:11 立案，改动在其后约 40 分钟。
- 交叉线索：`crates\tl-kernel\tests\no_fake_echo_semantics.rs:112` 有注释"归 `TL-L5-RUN-PATH-STALE-SLOT`"，该测试文件属 `TL-L5-NO-FAKE-ECHO`（我这条线上游），但**我没有找到能证明"是谁写的 `runner.rs` 这段"的直接证据**。
- 因此按你的口径写：**"修复来源未定位"**；同时明确一句：**本轮我没有改任何一字节**（本轮我的改动只有 `indexing.rs` 的 `:593`/`:607`，属另一单 `TL-L5-INDEX-OVERRUN-MSG`）。

---

## 5. 同一份 workspace 的读写方（证明不泄漏失败中间态）

| 角色 | 位置 | 说明 |
|---|---|---|
| 写入（VM 侧） | `runner.rs:1144` `sync_initial_vars(initial_vars, &vars)`，在 `:1145 outcome?` 之前 | 成功/失败两路都写回，写回内容就是 VM 自己的 `vars` |
| 承接（session 侧） | `run.rs:1546-1552` `&mut self.variable_array` | 直接就地更新，无中间副本 |
| 初始化（每次执行前） | `run.rs:851` `prepare_variable_array_for_execution(...)` | 用上次结果起底，不是 `vec![Num(0.0)]` 空白起底 |
| 取值（回显用） | `run.rs:1032-1033`、`:1069-1070`、`:1122-1136` | 按 `display_context` 的 var_id 从 `self.variable_array` 读 |
| **仍是门（残留）** | `run.rs:1177` `if error.is_none() { ... }` 拦住 `workspace_bindings` / `workspace_values` 更新 | **失败路径只同步了值数组，没同步名字绑定** |

### 5.1 残留的实测证据（不属本单验收项，已由 Leader 另立 `TL-L5-FAILED-RUN-VARS-BINDING`）

MCP 会话（exe `4338FF18`，与 `2A1078CE` 同源同批）先 `run` 失败脚本 `s1_const_then_fail.m`、再调 `vars`：

```
id=3 → {"result":[{"text":"x = 1\nERROR: boom\n","type":"text"}]}
id=4 → {"result":[{"text":"[]","type":"text"}]}
```

即：**Echo 值对了（`x = 1`），但会话没有把 `x` 发布出去**（`vars` 返回 `[]`）。原始字节 `MCP_new_4338ff18_s1_const_then_fail.stdout.bin` / sha `11278D51…31DFB` / 1031 B。

MATLAB 侧真值已采：`u1_after_fail_who`（`try … catch … end` + `who`）→ `x` 仍在（48 B / `666AC810…751C2`）。**即 MATLAB 保留，TL 目前不保留 —— 这是真缺口，但不在本单范围。**

---

## 6. 仍未对齐 MATLAB 的两点（本单不修，仅登记）

1. **成功路径多语句整段不回显**：`s5`（`x = 1` / `y = 1+2` / `[a,b] = deal(1,2)` / `z = 42;`）在 `E274FD2D`、`A9E30D42`、`614F2B43`、`2A1078CE` **四颗 exe 上 stdout 都是 0 B**，而 MATLAB 输出 76 B 四段回显。这是"run 路径非末条回显缺失"，已在既有单 `TL-RUN-EXPR-ECHO` 名下，**不是本单引入，也不因本单修复**。
2. **回显形态**：TL 行内 `x = 1`，MATLAB 块式 `x =` + 空行 + 右对齐 `     1`（含 `ans` 形态），属 `TL-DISPLAY-ANS-BLOCK` 范围。

---

## 7. 回归测试状态

**BLOCKED-BY-OTHER-OWNER**（按 Leader 口径，不算本单失败）：

- 我 20:37:54 起 `cargo test -p tl-kernel --test no_fake_echo_semantics`，一直被 `Blocking waiting for file lock on build directory` 挡住。
- 占锁者：`pid 7584` `cargo build -p tl-cli -p tl-mcp-server`（20:17:01 起，parent 12256），Leader 20:40 已确认为 numeric-core-lead 的 `TL-OPTIMSET-IMPL-V2` 构建。按令**不 kill、等锁**。
- 本单**零代码改动**，因此不存在"我的改动引入回归"；`-p tl-interpreter` 全量回归我未跑到，**记为未验证**，锁释放后补跑。

---

## 8. 结论

**GO-WITH-RISK**（口径：**缺陷已不复现 + 修复来源未定位**）

- 现役 `2A1078CE` 在 10 格上与 MATLAB 真值在**值与有无回显**上一致（块式形态差异另计），单里报的 `x = 0` 类错值已消失；`E274FD2D` 复现，`A9E30D42` 仍复现，`614F2B43` 起正确 —— 缺陷窗口夹死到 `runner.rs` 的一次改动（12-07 20:18:16）。
- 风险：① 修复作者未定位（无 git 可用）；② `run.rs:1177` 的名字绑定门仍是缺口（已另立 `TL-L5-FAILED-RUN-VARS-BINDING`，真值已备）；③ 成功路径整段不回显（`TL-RUN-EXPR-ECHO`）；④ `cargo test -p tl-interpreter` 未跑（锁被他人占用）。

### 本目录产物

| 文件 | 说明 |
|---|---|
| `s1..s5_*.m` / `t1..t5_*.m` / `u1_after_fail_who.m` | 11 个用例脚本（s 族=单里给的形态，t 族=MATLAB 有效形态） |
| `run_matlab_psi.ps1` | MATLAB 逐格采集，**PSI 方式，这次采到 exit code** |
| `capture_tl_run.ps1` | TL 字节级采集（`-Exe/-ExpectSha256/-Tag/-Cases`） |
| `capture_mcp_run_then_vars.ps1` | MCP 会话：`run` 失败脚本后接 `vars` |
| `MATLAB_<case>.std{out,err}.bin` | R2026a 真值原始字节 |
| `matlab_run_path_truth.tsv` | 真值汇总（后一批；前一批 sha 已在报告中固化） |
| `TL_before_2a1078ce_*` / `tl_run_path_before_2a1078ce.tsv` | 现役 exe 10 格 |
| `TL_cited_E274FD2D_*` / `tl_run_path_cited_E274FD2D.tsv` | 单里点名 exe 10 格 |
| `TL_bisect_A9E30D42_*` / `tl_run_path_bisect_A9E30D42.tsv` | 二分：只含 `run.rs` 改动 |
| `TL_bisect_614F2B43_*` / `tl_run_path_bisect_614F2B43.tsv` | 二分：含两个文件改动 |
| `MCP_new_4338ff18_s1_const_then_fail.std{out,err}.bin` | 残留缺口证据（`vars` → `[]`） |

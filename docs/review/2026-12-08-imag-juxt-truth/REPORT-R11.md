# r11 收窗报告 — IMAG 并置修复（`expr.rs:140-142` → 无条件 break）

窗口：`TL_BUILD_R11`，触发 04:24:42（`schtasks`）/ 04:24:24（`Get-ScheduledTaskInfo`）—— 两来源差 18 秒，**未解释，原样并列**。
构建：`==== START 2026/12/11 4:24:43.02 ====` → `Finished dev profile … in 40m 21s` → `EXIT=0` → `==== END 5:05:06.70 ====`。
日志：`F:\tl_tmp\r11\build-r11.log`，6,536 B / mtime 05:05:06.705。任务 `RunLevel=Limited`（`/RL HIGHEST` 注册被拒：`错误: 拒绝访问。`）/ `LogonType=Interactive` / `UserId=admin` / `ExecutionTimeLimit=PT0S`。

---

## 1. 新锚（窗口关闭后采）

| 对象 | bytes | sha256 | mtime |
|---|---|---|---|
| `target\debug\tensorlab.exe` | 180,822,528 | `dc88b52c25492a4b836b6c63b6251340fb2956dc3f26292161a0c00eba443862` | 2026-12-11 05:04:48.775 |
| 冻结副本 `exe-frozen\tensorlab-DC88B52C.exe` | 180,822,528 | `dc88b52c25492a4b836b6c63b6251340fb2956dc3f26292161a0c00eba443862`（**值与源逐位相等**，`bytes_equal=True sha_equal=True`） | 2026-12-11 05:04:48.775（copy 保留 mtime，与源相同） |

**「三处相同」的准确指代（防止被读成 r10≡r11）**：三处 = `target\debug\tensorlab.exe` + 两份 `exe-frozen\tensorlab-DC88B52C.exe`（分别位于 `2026-12-08-imag-juxt-truth\exe-frozen\` 与 `2026-12-09-l2-elfun-inv-inf\exe-frozen\`），三者同为 180,822,528 B / `dc88b52c25492a4b836b6c63b6251340fb2956dc3f26292161a0c00eba443862` / mtime 05:04:48.775。

**r10 锚仍在同目录、未被覆盖**：`2026-12-09-l2-elfun-inv-inf\exe-frozen\tensorlab-E223E4F4.exe` — 180,822,528 B / `e223e4f4154b69d2abde47d37308ca701d70166a78acfad5222f0c20b67e2396` / mtime 2026-12-11 01:45:10.828。**与 r11 的 sha 不同**（字节数相同），改前/改后对照的基础即建立在 sha 不同上，`tensorlab-E223E4F4.exe` 与 `tensorlab-DC88B52C.exe` **不得混称**。

**陷阱与应对**：r11 与 r10 **字节数完全相同**（180,822,528），只有 sha 不同 ⇒ 大小、sha 都不能互证。r11 生效的唯一证据是**行为**（见 §3/§4）。

## 2. 污染检查（三行）

| 探针 | 结果 |
|---|---|
| 阳性 `lastwarn: too many input arguments`（`lastwarn.rs:29` 逐字） | **ABSENT** |
| 阳性对照 `warning: invalid input arguments`（`warning.rs:292`） | **PRESENT**（说明二进制里字符串可被检出，检查非空转） |
| 阴性 `ZZ_NO_SUCH_STRING_9f3a1c` | **ABSENT** |

**可复验指向物（05:1x 补）**
- 探针脚本：`CHECK-POLLUTION.ps1` — **1,214 B / LF 21 / CR 0 / `f68ff4c45719e1f9dc3cf2c54eebce6f0723078ffedaeb379507e5b95bef3a1c`**
- 实跑命令（原文）：
  ```
  powershell -NoProfile -ExecutionPolicy Bypass -File CHECK-POLLUTION.ps1 -Exe exe-frozen\tensorlab-DC88B52C.exe -Out raw\pollution-r11.out.txt
  ```
- 结果落盘：`raw\pollution-r11.out.txt` — **431 B / LF 7 / CR 0 / `4338fe6375a42983de9dea3e9fcdf24cd3ec5db0076a0d63b1746523a31d0a00`**，退出码 **0**
- 落盘原文：
  ```
  EXE=F:\软件开发\TensorLab\docs\review\2026-12-08-imag-juxt-truth\exe-frozen\tensorlab-DC88B52C.exe
  EXE_BYTES=180822528
  EXE_SHA256=dc88b52c25492a4b836b6c63b6251340fb2956dc3f26292161a0c00eba443862
  P1_POSITIVE_ABSENT_REQUIRED='lastwarn: too many input arguments' => False
  P2_POSITIVE_CONTROL_PRESENT_REQUIRED='warning: invalid input arguments' => True
  P3_NEGATIVE_ABSENT_REQUIRED='ZZ_NO_SUCH_STRING_9f3a1c' => False
  VERDICT=CLEAN
  ```
- 判读逻辑写死在脚本里：`CLEAN` 当且仅当「P1 不在 **且** P2 在 **且** P3 不在」，否则 `POLLUTED_OR_PROBE_BROKEN` 并 exit 1 —— **单独一个 ABSENT 不算干净**，须有阳性对照在场。

> 判读：**这一代 exe 不含 numeric 03:20–03:21 那段已撤回代码** ⇒ 可作 IMAG 验收锚。前提事实（**转述，未取原始行**）：numeric 03:29–03:30 已撤回三文件、并报 `git status --porcelain` 现采为空；本轮构建的「干净树」结论即依赖此**声称**。本机 shell 无 git（PATH / 三处常见安装路径 / HKLM·HKCU `GitForWindows` 均无），我**无法复验**；在拿到 numeric 的原始命令行输出（文件 + bytes + sha256 + 行号）之前，该句只作转述、不作事实。

## 3. 18 格：同批 r10 冻结件 vs r11 冻结件（逐格比差）

单次批内跑完全部 18 格，两 exe 同脚本同参数（`run <case>.m -TimeoutMs 90000`），输出落 `raw\<case>_r10b.out.bin` 与 `raw\<case>_r11.out.bin`。

- **仅 4 格不同**，其余 14 格逐字节相同（比的是 `.out.bin`；`.err.bin` 恒为 `[VM n ms]` 计时行，**不参与判等**，其 sha 随当次毫秒数变化，不得据 err sha 不等主张回归）：

| 格 | r10b（改前） | r11（改后） | MATLAB 真值 | 判定 |
|---|---|---|---|---|
| i01 `[1 -2i]` | `1×1  1-2i` | **`1×2  1  -2i`** | 1×2，元素 `1`、`-0-2i` | 朝真值 |
| i05 `[1 -2i 3]` | `1×2  1-2i 3` | **`1×3  1  -2i  3`** | 1×3 | 朝真值 |
| i08 `{1 -2i}` | `cell 1×1 [1-2i]` | **`cell 1×2 [1] [-2i]`** | cell 1×2 | 朝真值 |
| n01 `[a -2i]` | `1×1  1-2i` | **`1×2  1  -2i`** | 1×2 | 朝真值 |

- 机检：`CHECK18.ps1 -Mode check -Tag r11` → **18/18 PASS，exit 0**；`-Tag r10b`（对照）→ 14 PASS / 4 FAIL（FAIL 恰为上表 4 格，`sha unchanged (expected change)`）。
- 网自检：`-Mode selftest` → `SELFTEST_A_change_set_matches=True`、`SELFTEST_B_tamper_turns_FAIL=True`、`SELFTEST_RESULT=PASS`。

## 4. guard 4 格：三方 sha 逐位相等（断言，非肉眼）

| 格 | 源码 | r10 == r10b | r10 == r11 | sha 前缀 |
|---|---|---|---|---|
| g1 | `a=5; disp(a -2);` | True | **True** | `2BFFC29C16B4` |
| g2 | `a=5; disp(a - 2);` | True | **True** | `6479493F12B6` |
| g3 | `f=@(z) z*10; disp(f(-2));` | True | **True** | `0B79BF2E8E33` |
| g4 | `x=[1]; y=x -2; disp(y); disp(size(y));` | True | **True** | `3B464CBC2B14` |

`GUARD_SUMMARY tag=r11 fail=0`、`tag=r10b fail=0` ⇒ 矩阵外间距语义**零外溢**。

> 说明一处过程瑕疵：`-Tag r10b` 首次跑出 `GUARD … fail=4`，原因是 guard 文件按 `<case>.<tag>.out.bin` 命名，当时还没有 `r10b` 这一套；补齐后 fail=0。**属取件命名时序问题，不是回归**。

## 5. 顺带测的三条并置形式（Leader 点名）

| 格 | 源码 | r10 | r11 | MATLAB R2026a |
|---|---|---|---|---|
| j1 | `v = 2i` | `1×1  2i` | `1×1  2i` | `0.0000 + 2.0000i` 1×1 ✅ |
| j2 | `v = 3i` | `1×1  3i` | `1×1  3i` | `0.0000 + 3.0000i` 1×1 ✅ |
| j3 | `v = [1 2 3]i` | `1×3  1 2 3` | `1×3  1 2 3` | **报错 `MATLAB:m_missing_operator`** ❌ |

- j1/j2 **不区分 r10 与 r11**（改前就对）⇒ 它们不能当 r11 的判据；真正的判别集是 §3 那 4 格。
- j3 是**新发现、与本单改动无关的既有分歧**：MATLAB **报错**，TL 两侧都把 `i` 吃掉当 `1×3` 返回。属「不报错而算错」类，性质比报错严重。**本单不改、不修、不扩范围**，登记为缺口候选待定号。

## 6. 构建时长真因（Leader 指示入结论）

本轮 `cargo`/`rustc` 在链接阶段长时间 CPU 增量≈0（Leader 04:37 两次采样 delta 0～0.06）而 `deps` 仍在推进 —— 即**卡在 I/O 而非 CPU**。`target` 在 `F:` 盘（非内置 NVMe）。⇒ r11 的 `40m 21s`、r10 的 `51m45s`、以及前两窗「死在收尾前 6 秒」，**机械主因指向磁盘吞吐，不是「窗口开得太短」**。

## 7. 未做（边界自检）

- 未改 `tests\`、未改 `toolbox_compare.mjs` 或任何尺子、未新增用例。
- 未动 `Cargo.*` / `CARGO_PROFILE_*`。
- 未在 `target\` 里当锚；证据全部落 `docs\review\` 与 `F:\tl_tmp\r11\`，无 `%TEMP%`。
- 未开第二个长任务（窗口已交回 Leader）。

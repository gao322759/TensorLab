# V2 重建 —— 构建前冻结树回执

> 性质：**构建前**回执（闸二第一项）。本文件在起 cargo **之前**落盘，用于证明"起建那一刻树是这一份"。
> 作者：numeric-core-lead　　落盘时间：2026-12-08 21:52–21:53（+08:00）
> 行数一律口径B（= LF `0x0A` 计数 = `ReadAllLines`，本批四文件三者相等，末字节均 `0x0A`）。

## 1. 前置门状态

| 项 | 状态 | 依据 |
|---|---|---|
| 闸一 | **通过**（Leader 21:49 裁定） | 3176 四项齐：`EXITCODE=0`；`Finished test profile … in 12m 24s` → `test result: ok. 2 passed; 0 failed; 0 ignored`；树状态核对；「不等于现役 exe 结论」声明 |
| 闸二 | **开**（Leader 21:49 裁定） | 允许起重建；本回执即闸二要求的构建前证据 |
| 3080 结局 | **该轮未执行（日志无 test result）** | Leader 21:49 定性：21:19 被杀的是父 PowerShell(8960)，cargo 存活编至 `librunmat_runtime` 落盘 21:30:03、21:30:09 自退，日志无 `Finished`/无 `test result`/无 `error[`，`deps` 无新 `tl_interpreter-*.exe` ⇒ **不得写成通过** |
| 缓存出处（**已知风险项，不阻塞**） | 3176 未做 `cargo clean -p`，踩在 3080 那轮缓存上 | Leader 判定不用 clean -p 重来；理由：功能验证不亚于缓存出处证据 / 全量重编≈40min 挤掉 critical path / 重建后若功能异常再 clean -p 定位 |

## 2. 起建前置条件实测（21:52:25）

| 检查 | 实测 |
|---|---|
| `cargo` / `rustc` 进程 | **NO_CARGO_NO_RUSTC**（`Get-Process` 匹配 `cargo|rustc` 为空） |
| `CARGO_*` 环境变量 | **无**（`Get-ChildItem Env: \| ? Name -like 'CARGO_*'` 返回空 ⇒ 不存在 `CARGO_PROFILE_*`，也没加过） |
| 物理内存 | `FreePhysicalMB=9538` / `TotalMB=16252` ⇒ **不紧**，故**未加 `-j 1`**，与 build #2（47m59s 成功）同配置 |
| target 产物（**仅存在性/mtime，未取指纹**） | `target\debug\tensorlab.exe` 180,750,848 B / 21:04:35；`target\debug\tl-mcp-server.exe` 180,544,000 B / 21:04:31 |

## 3. 构建前四项树三元组（重取，对照 Leader 21:36 那份）

| 文件 | bytes | 行数(LF/B) | mtime | sha256 | 与 21:36 版 |
|---|---:|---:|---|---|---|
| `third_party\runmat\runmat-runtime\src\builtins\math\optim\optimset.rs` | 24,747 | 659 | 2026-12-08 21:15:10 | `2F5F8C0CDC18BB7D5FB59539E947E90B7DE0C53804BFB5CB3774B9098B4AF95D` | **逐字符相同** |
| `…\math\optim\common.rs` | 31,086 | 885 | 2026-12-08 20:16:49 | `3701185FBFA3469EC3A33F52517EED7AC8DE46D628A9E42577A39A0367022C05` | **逐字符相同** |
| `…\math\optim\fminunc.rs` | 62,555 | 1,708 | 2026-12-08 20:10:47 | `A2AF3C0C94F1AB6F75894DD2B54A32E6CB45889158327A873B6090D9438F78EF` | **逐字符相同** |
| `…\builtins\common\indexing.rs`（交界文件，只读） | 44,971 | 1,135 | 2026-12-08 19:31:20 | `CCC9580365333ECEB4E91174274AA51B30FDC75F176C796575877B44C2520FCE` | **逐字符相同** |

结论（限定在本表范围内）：21:36 → 21:52 期间这四项**未漂移**；`indexing.rs` 仍为 `CCC95803…C2520FCE`，即我未触碰交界文件。

## 4. 构建方式与窗口纪律

- 命令：`cargo build -p tl-cli -p tl-mcp-server`（`C:\Users\admin\.cargo\bin\cargo.exe`，工作目录 = 仓库根）。
- 驱动：`.tmp\optimset\build_v2c.cmd`，**detached 启动**（WMI `Win32_Process Create`），退出码由 cmd 的 `%ERRORLEVEL%`
  写入 `build_v2c.done.txt`，**不靠推断**。
- 窗口内自我约束（逐条承诺并事后自证）：
  1. **不改任何源码**（构建前四项三元组即冻结凭证，重建后重取比对）；
  2. **不对 target 产物取指纹**（窗口内只看存在性/mtime/大小）；
  3. 不加不改任何 `CARGO_PROFILE_*`（本轮全程未设任何 `CARGO_*`）；
  4. **只我一个 cargo**（Leader 已通知 runtime 在本轮结束前不起构建；起建时进程表为空，已实测）。

## 5. 异常处置顺序（Leader 22:00 定，记录以备中途触发）

- **OOM 或 link 失败** ⇒ **同树 `-j 1` 重试**；**不是** `cargo clean -p`。
  理由（Leader 原话意）：先孤立"并行度"这一个变量；`clean -p` 会把"是不是缓存问题"与"是不是并行度问题"混成一团。
- 本轮**不做** `-j 1` 预置（Free 9,538 MB / Total 16,252 MB，且与 build #2 `47m59s` 成功那次**同配置**）；
  Leader 22:00 明确「中途变更一个未在本树验证过的参数，风险高于内存本身」⇒ 参数一个一个动。

## 6. 驱动模板（坑 45 参考实现，Leader 22:00 要求留档）

驱动形态：`cmd.exe /c build_v2c.cmd`，由 **WMI `Win32_Process Create`** 拉起（独立存活），
退出码由 **cmd 的 `%ERRORLEVEL%`** 落盘，**不靠 `Start-Process -Wait` 的返回值、不靠推断**。
（此前 build #1/#2 用 `Start-Process -PassThru -Wait`，驱动 PID 14168 至今未返回 ⇒ `EXIT` 一直是「未取证」，本模板即为此改。）

`.tmp\optimset\build_v2c.cmd` 原文（419 B，ASCII only；CJK 路径一律用 `%~dp0` 派生，不写字面量）：

```
@echo off
setlocal
set CARGO=C:\Users\admin\.cargo\bin\cargo.exe
set DIR=%~dp0
set OUT=%DIR%build_v2c.out.log
set ERR=%DIR%build_v2c.err.log
set DONE=%DIR%build_v2c.done.txt
cd /d "%DIR%..\.."
echo START=%DATE% %TIME%> "%DONE%"
echo CMD=cargo build -p tl-cli -p tl-mcp-server>> "%DONE%"
"%CARGO%" build -p tl-cli -p tl-mcp-server > "%OUT%" 2> "%ERR%"
echo EXIT=%ERRORLEVEL%>> "%DONE%"
echo END=%DATE% %TIME%>> "%DONE%"
```

`build_v2c.done.txt` 格式（四行，机器可判）：

```
START=2026/12/08 周二 21:57:08.16
CMD=cargo build -p tl-cli -p tl-mcp-server
EXIT=<%ERRORLEVEL%，构建结束才写>
END=<结束时间戳>
```

判读规则：`done.txt` 里**出现 `EXIT=` 才算有退出码**；未出现即「构建仍在跑或驱动已死」，二者用进程表区分，**不得当成 exit=0**。
拉起方式（实测 `ReturnValue=0`）：

```powershell
$cmd = 'cmd.exe /c "<repo>\.tmp\optimset\build_v2c.cmd"'
Invoke-CimMethod -ClassName Win32_Process -MethodName Create -Arguments @{CommandLine=$cmd}
```

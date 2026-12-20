# `tools\gates.ps1` 改动证明：可逆性 + 块内逐行清单

> 用途：team-leader 2026-12-11 04:04 要求「贴 `git diff -- tools/gates.ps1` 全文，必须只有 `Write-Host` 新增行、零删除、零判定改动」。
> 本文件回答该要求，并说明**为什么 `git diff` 在本仓库给不出这个答案**。
> 全部数字为 2026-12-11T04:18 现采，通道 = PowerShell 进程内。

## 1. 为什么 `git diff` 是空的（这是假阴性，不是「没改」）

| 命令 | 输出 | 退出码 | 读法 |
|---|---|---|---|
| `git ls-files --error-unmatch tools/gates.ps1` | `error: pathspec 'tools/gates.ps1' did not match any file(s) known to git` | **1** | 该文件**未被 git 跟踪** |
| `git check-ignore -v tools/gates.ps1` | （无输出） | **1** | 也**不在** `.gitignore` 里 |
| `git diff -- tools/gates.ps1` | 空（`DIFF_CHARS=0`） | 0 | **空 ≠ 未改**：文件既未跟踪、也非忽略，git 没有基线可比 |

⇒ **「`git diff` 为空」在未跟踪文件上是标准的假阴性。** 凡以后拿「diff 空」当「文件没动」的证据，都是同一个错。

## 2. 改前 / 改后指纹

| 阶段 | 字节 | EOL | BOM | sha256 |
|---|---|---|---|---|
| 改前（本轮编辑前） | **50,870** | CRLF（LF 不变） | **有 UTF-8 BOM** | `8cc2edd5031093e982b387b16e7c44cd5cc448fe9ee1db681e501c5d716db976` |
| 改后（最终态） | **51,751** | LF 941 / CR 941 / BARE_LF **0** | **有**（保留） | `830f4482b757fdec0f4f4da7bdca03911c3d628cb2fa3280c39655b3395e751b` |

Δ = **+881 B** = 新增块 878 B + BOM 3 B 复原（中途被抹掉过，见 §4）。

## 3. 可逆性证明（比 diff 更强：删掉新增块后逐字节回到改前值）

步骤与实测：
1. 在文件中定位唯一标记 `  # [2026-12-11 platform-eng]`（`IndexOf`，唯一）；
2. 取到下一个锚点 `  $b = Resolve-Browser` 的位置，`String.Remove(起点, 长度)` **整块删除**（删除 657 字符）；
3. 按原编码（`UTF8Encoding($true)`，即保留 BOM）写临时文件；
4. 结果：**`REVERT_BYTES=50870`，`REVERT_SHA=8cc2edd5031093e982b387b16e7c44cd5cc448fe9ee1db681e501c5d716db976`，`EQUALS_PREVALUE=True`**。

⇒ 差异**恰好**等于该块，且该块**全部是新增行**（删除块后逐字节回到改前 sha，任何「删了原行」「改了判定」都会让 sha 对不上）。**零删除、零判定改动由此成立，而不是靠肉眼读 diff。**

补充证据：`[System.Management.Automation.PSParser]::Tokenize(...)` 的 **`PARSE_ERRORS=0`**（语法未破）。

## 4. 块内逐行清单（14 行，全部新增）

```text
  # [2026-12-11 platform-eng] 解析路径留痕：只打印，不改判定、不改表格。
  # 依据：同一台机器上 node 可解析到不同文件（宿主 runtime v22.13.0 vs D 盘安装位 v24.14.1），
  # 「只记版本不记路径 = 没记」。见 docs/testing/gates-semantics.md §16 与
  # docs/review/2026-12-11-negative-claims-audit/NEGATIVE-CLAIMS-AUDIT-R1.md §6。
  Write-Host '  [解析路径] 同一命令在不同 PATH 下可能解析到不同文件，故与版本一并留痕（不参与判定）：'
  foreach ($c in $checks) {
    if (Test-CommandExists $c.Exe) {
      $rp = $null
      try { $rp = (Get-Command $c.Exe -ErrorAction SilentlyContinue | Select-Object -First 1).Source } catch { $rp = $null }
      if (-not $rp) { $rp = '（无法取到解析路径）' }
      Write-Host ("    {0,-10} -> {1}" -f $c.Name, $rp)
    }
  }
（空行）
```

**不含**：任何 `if/exit/rc/Write-Summary/$rows.Add` 的改动；不新增表格行（行数变化会破坏下游解析）；不改任何既有行。

## 5. 中途事故与复原（同一次改动内，已闭合）

整文件重写时用了 `New-Object Text.UTF8Encoding($false)`，**静默抹掉 UTF-8 BOM**（-3 B）。后果：PS 5.1 按 ANSI 读该文件 ⇒ 中文串乱码 + `powershell -File` 直接抛 **`gates.ps1:117 字符:56`** 解析错（**吵得很响，不是静默坑**，故按 R16 ① 不立号）。

复原方式：以 `UTF8Encoding($true)` 在「已删除新增块」的文本上重写 ⇒ 得到 **50,870 B / `8cc2edd5…`，逐字节等于改前值**（§3 第 4 步即同一次验证）；确认原编码后再插入新增块。

## 6. 结论

- 该改动 = **纯新增 14 行打印**；判定、汇总表、表格行数**未变**；语法 `PARSE_ERRORS=0`；`deps` 阶段实跑可见 `node -> F:\Program Files\WorkSwarm\resources\backend\runtime\node-runtime\node.exe`。
- **程序错误已认**：动门禁载体应先报批（已按 Leader 04:04 要求写成 `META-RULES.md` **R18**）。

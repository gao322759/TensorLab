<#
.SYNOPSIS
  TensorLab P0-A 门禁执行包（Windows PowerShell 5.1+ / PowerShell 7+）

.DESCRIPTION
  与 tools/gates.sh 阶段一一对应：deps / fmt / check / layers / test / compare / gui / all。
  每条门禁把「命令 + 退出码 + 尾部 40 行输出」追加到 docs/review/P0A-gates-raw.md。
  本脚本不安装任何东西、不联网、不做暂存或提交动作、不修改源码。

.PARAMETER Stage
  preflight | deps | fmt | check | layers | test | compare | gui | all（默认 all）

.PARAMETER Jobs
  【兼容别名；2026-12-07 起默认值改为 1】test 步骤的 cargo `-j` 值。
  保留此参数只为不打断既有调用方；**新调用请用 -TestJobs**。两者都传且不等时以 -TestJobs 为准，并在 note 里显式写出冲突。

.PARAMETER TestJobs
  test 步骤的 cargo `-j` 值。**0 = 未指定 ⇒ 走默认串行（-j 1）**。
  为什么默认串行（实测，2026-12-07 15:00–15:2x）：`cargo test --workspace` 一次带 5 个 test bin
  并行链接，每个 PDB 1.1–1.27 GB，16 GB 内存被打到剩 ~400 MB、链接阶段长时间无产物更新 ——
  **门禁自己把机器压死**会直接制造 INC/超时，等于用环境问题污染证据。
  传 >1 时**不是禁止**，但 note 与 raw 会显式写明并发度与内存风险（不得静默使用）。

.PARAMETER ExcludeDesktop
  test 步骤加 --exclude tl-desktop（会在记录里显式写明"排除了什么"）。

.PARAMETER Browser
  gui 步骤的浏览器路径（chrome.exe / msedge.exe）。缺省时脚本会尝试 Windows 默认路径。

.PARAMETER NoMatlab
  compare 步骤加 --no-matlab（默认 $true；设 -NoMatlab:$false 需本机 MATLAB R2026a）。

.PARAMETER RawOut
  原始输出落盘路径，默认 docs/review/P0A-gates-raw.md。

.PARAMETER Exe
  asserts 步骤要验证的 TensorLab 二进制（绝对或相对路径）。**必传**：
  未传或路径不存在 => 判 FAIL「未指定二进制，检查未执行」，**不回落到任何默认 exe**
  （默认 exe 可能处于修复前/修复后不同状态，回落等于让门禁说谎）。判定时会回显其 SHA-256 与 mtime。

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File tools/gates.ps1 -Stage all
.EXAMPLE
  powershell -ExecutionPolicy Bypass -File tools/gates.ps1 -Stage test -ExcludeDesktop            # 默认串行（-j 1）
  powershell -ExecutionPolicy Bypass -File tools/gates.ps1 -Stage test -TestJobs 4 -ExcludeDesktop # 显式并行（note 会写内存风险）
.EXAMPLE
  powershell -ExecutionPolicy Bypass -File tools/gates.ps1 -Stage asserts -Exe target/release/tensorlab.exe
#>
[CmdletBinding()]
param(
  [ValidateSet('preflight','deps','fmt','check','layers','test','compare','gui','asserts','all')]
  [string]$Stage = 'all',
  [int]$Jobs = 1,          # 兼容别名（2026-12-07 起默认串行 1，见 .PARAMETER Jobs）
  [int]$TestJobs = 0,      # 0 = 未指定 ⇒ 串行默认；>1 = 显式并行（note 会写内存风险）
  [switch]$ExcludeDesktop,
  [string]$Browser = '',
  [bool]$NoMatlab = $true,
  [string]$RawOut = 'docs/review/P0A-gates-raw.md',
  [string]$Exe = '',
  # 关掉 git/cargo/rustc 的兜底探测（负对照实验用：只有关掉它才能证明"缺 cargo 时门禁不绿"）
  [switch]$NoToolFallback,
  # 自检：注入合成判定行以验证"未定判定 ⇒ INCONCLUSIVE"，**不执行任何 stage**（不构建、不联网）。
  # 用法：-SelfTest pass,blocked / -SelfTest skip / -SelfTest fail
  [string]$SelfTest = ''
)

$ErrorActionPreference = 'Continue'
$Root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
Set-Location $Root
$script:Summary = New-Object System.Collections.ArrayList
$Log = Join-Path ([System.IO.Path]::GetTempPath()) ("p0a-gates-{0}.log" -f $PID)

# —— 环境补救（2026-12-07 12:20 platform 加）——
# 事实：本仓库在 Windows 上跑 gates 时，git / cargo / rustc **常不在当前进程 PATH 上**
#   （git 装在 `D:\Program Files\Git\cmd`、cargo 装在 `%USERPROFILE%\.cargo\bin`）。
# 不补救的直接后果：preflight 写「git 不可用 / 未提交 n/a / cargo 未找到」，即"这次判定绑不上代码版本"。
# 【已修正的说法，2026-12-07 12:35 实测】cargo 缺失时 fmt/check/layers/test 走的是
#   Invoke-Gate -> `cargo ...` -> CommandNotFoundException -> rc=1 => **FAIL（红）**，不是 SKIP。
#   真正的 SKIP 只来自 compare / gui 的前置件检查（node/浏览器/脚本/版本）——
#   而**旧版把这些 SKIP 当"非失败"**，于是 `0 FAIL / n SKIP` 仍以 rc=0 退出 => 那才是假绿（已按 Leader 红线改为 INCONCLUSIVE，见 Write-Summary）。
$script:EnvFixes = New-Object System.Collections.ArrayList
# 2026-12-07 15:3x（任务 TL-GATE-TEST-JOBS）：$Jobs 自带默认值 1，所以「是否被显式传入」必须看绑定表，不能靠值判断。
$script:JobsExplicit = $PSBoundParameters.ContainsKey('Jobs')
function Add-ToolFallback([string]$Name, [string[]]$Candidates) {
  if ($NoToolFallback) { return }   # 负对照模式：不做任何 PATH 补救
  if (Get-Command $Name -ErrorAction SilentlyContinue) { return }
  foreach ($c in $Candidates) {
    if ($c -and (Test-Path $c)) {
      $dir = Split-Path $c -Parent
      if (($env:PATH -split ';') -notcontains $dir) { $env:PATH = $dir + ';' + $env:PATH }
      [void]$script:EnvFixes.Add("$Name => $c")
      return
    }
  }
  [void]$script:EnvFixes.Add("$Name => 未找到（已探测 $($Candidates -join ' | '))")
}
Add-ToolFallback 'git'   @('D:\Program Files\Git\cmd\git.exe', 'C:\Program Files\Git\cmd\git.exe', (Join-Path $env:USERPROFILE 'scoop\shims\git.exe'))
Add-ToolFallback 'cargo' @((Join-Path $env:USERPROFILE '.cargo\bin\cargo.exe'))
Add-ToolFallback 'rustc' @((Join-Path $env:USERPROFILE '.cargo\bin\rustc.exe'))

# -NoToolFallback：负对照用。关掉兜底后本进程不会把 ~/.cargo/bin 塞进 PATH，
# 于是"cargo 缺失"这一场景可以被真实复现（而不是靠嘴说）。
if ($NoToolFallback) {
  [void]$script:EnvFixes.Add('已显式 -NoToolFallback：兜底探测关闭（负对照模式）')
}

# 探测留痕（Leader 2026-12-07 12:27 要求）：不仅报版本，还要报**绝对路径**。
# 理由：rustup shim 与真实 toolchain 是两个不同的 cargo，只报版本无法判别是哪一个。
function Resolve-ToolPath([string]$Name) {
  $c = Get-Command $Name -ErrorAction SilentlyContinue | Select-Object -First 1
  if (-not $c) { return '' }
  if ($c.Path) { return $c.Path }
  if ($c.Source) { return $c.Source }
  return ('（存在，但拿不到路径：CommandType=' + $c.CommandType + '）')
}
# 本次运行标识：raw 是追加模式，靠它把历次运行的段落分开（避免 4 段汇总表被误读成 4 份结果）
$script:RunId = (Get-Date).ToUniversalTime().ToString('yyyyMMddTHHmmssZ') + "-$PID"

function Now-Utc { (Get-Date).ToUniversalTime().ToString('yyyy-MM-dd HH:mm:ss') + ' UTC' }

# raw 文件的绝对路径（$RawOut 可能是相对路径；.NET 的 [IO.File] 不认 PS 的 location，必须显式拼 $Root）
function Get-RawPath {
  if ([IO.Path]::IsPathRooted($RawOut)) { return $RawOut }
  return (Join-Path $Root $RawOut)
}

# 写/追加一律 **不带 BOM**（2026-12-07 12:2x platform 改）：
#   PS 5.1 的 `Out-File -Encoding utf8` 会写 EF BB BF，导致下游 `^# P0-A` / `^CASE ` 首行锚定失效、
#   首字段变 `\uFEFF#`。这正是 docs/testing/matlab-output-encoding.md §4.5 反向提醒的同一个坑（allmargin 数成 6 条）。
$script:Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
# raw 落盘健康标志（2026-12-07 14:5x 加）：写失败/写后读回为空 => 结论不可接受（见 Write-Summary 的强制降级）。
$script:RawSick = $false
function Write-RawNoBom([string]$Path, [string[]]$Lines, [switch]$Append) {
  # 2026-12-07 14:5x 修：`-RawOut` 指向的目录不存在时，原实现每写一次抛一次异常，
  # raw **静默丢失**（stdout 仍有结论）—— 直接违反「没有落盘 raw 的 gates 结论不得引用」。
  # 现在：① 父目录缺失就建；② **写完立即读回校验**（文件存在且长度 > 0），否则置 RawSick 让结论降级。
  $dir = [IO.Path]::GetDirectoryName($Path)
  if ($dir -and -not (Test-Path -LiteralPath $dir)) { [void][IO.Directory]::CreateDirectory($dir) }
  $text = (($Lines -join "`r`n") + "`r`n")
  try {
    if ($Append) { [IO.File]::AppendAllText($Path, $text, $script:Utf8NoBom) }
    else { [IO.File]::WriteAllText($Path, $text, $script:Utf8NoBom) }
  } catch {
    $script:RawSick = $true
    Write-Host "!! RAW-WRITE-FAIL: $Path : $($_.Exception.Message)"
    return
  }
  # 读回校验（只看"存在且非空"，不比对内容——目的是防止"结论出来了但证据不在盘上"）
  if (-not (Test-Path -LiteralPath $Path) -or ((Get-Item -LiteralPath $Path).Length -le 0)) {
    $script:RawSick = $true
    Write-Host "!! RAW-WRITE-FAIL: 写后读回失败（文件不存在或为空）：$Path"
  }
}

function Ensure-Raw {
  if (-not (Test-Path (Get-RawPath))) {
    $head = @(
      '# P0-A 门禁原始输出（gates.ps1 自动生成）',
      '',
      '> 由 `tools/gates.ps1` **追加**写入。请**整份回传**给团队，不要删改。',
      '> ⚠ 追加模式：本文件保留历次运行的全部输出，**底部为最新一次**；',
      '>   每段以 `## 本次运行：<RUN_ID>（时间 / HEAD / stage）` 分隔，**不是多份不同结果**。',
      "> 机器：$([System.Environment]::OSVersion.VersionString)；时间：$(Now-Utc)",
      ''
    )
    Write-RawNoBom (Get-RawPath) $head
  }
}

function Get-GitHead {
  $h = ''
  try { $h = (& git -C $Root rev-parse --short HEAD 2>$null) } catch { $h = '' }
  if (-not $h) {
    # git 不在 PATH（Windows 上很常见）：退回读 .git/HEAD，至少别写成无信息的 n/a
    $f = Join-Path $Root '.git/HEAD'
    if (Test-Path $f) {
      $raw = (Get-Content $f -TotalCount 1)
      $h = "（git 不可用，取自 .git/HEAD：$raw）"
    } else { $h = 'n/a（无 git 且无 .git/HEAD）' }
  }
  return ([string]$h).Trim()
}

function Get-DirtyCount {
  $n = 'n/a'
  try { $n = @(& git -C $Root status --porcelain 2>$null).Count } catch { $n = 'n/a' }
  return $n
}

function Begin-Run {
  Ensure-Raw
  $lines = @(
    '',
    '------------------------------------------------------------',
    "## 本次运行：$($script:RunId)（$(Now-Utc)）",
    "- 阶段参数：-Stage $Stage；-Jobs $Jobs；-TestJobs $TestJobs；test 有效并发=$(Get-EffectiveTestJobs)；-ExcludeDesktop $([bool]$ExcludeDesktop)；-NoMatlab $NoMatlab",
    "- 仓库 HEAD：$(Get-GitHead)；未提交改动数：$(Get-DirtyCount)",
    ''
  )
  Add-Raw $lines
}

# preflight：把环境与版本写进 raw。没有 HEAD 的门禁结果无法绑定到代码版本。
function Invoke-Preflight {
  Ensure-Raw
  $lines = @(
    '',
    '## stage: preflight（环境与版本）',
    '',
    '| 项 | 值 |',
    '|---|---|'
  )
  $lines += "| 系统 | $([System.Environment]::OSVersion.VersionString) |"
  $lines += "| PowerShell | $($PSVersionTable.PSVersion) |"
  $lines += "| 运行 ID | $($script:RunId) |"
  $lines += "| git HEAD | $(Get-GitHead) |"
  $lines += "| 未提交改动数 | $(Get-DirtyCount) |"
  $fix = if ($script:EnvFixes.Count -gt 0) { ($script:EnvFixes -join '；') } else { '无' }
  $lines += "| 环境补救 | $fix |"
  # 探测留痕：版本 + **绝对路径**（rustup shim vs 真实 toolchain 只靠版本分不出）
  foreach ($n in @('git', 'cargo', 'rustc', 'node')) {
    $rp = Resolve-ToolPath $n
    if ($rp) { $lines += "| $n 路径 | ``$rp`` |" } else { $lines += "| $n 路径 | **未找到** |" }
  }
  foreach ($t in @(
      @{ N = 'cargo'; C = 'cargo -V' },
      @{ N = 'rustc'; C = 'rustc -V' },
      @{ N = 'node';  C = 'node -v' })) {
    $v = '未找到'
    try { $v = (& ([scriptblock]::Create($t.C)) 2>&1 | Select-Object -First 1) } catch { $v = '未找到' }
    $lines += "| $($t.N) | $v |"
  }
  $lines += ''
  Add-Raw $lines
  $lines | Where-Object { $_ -like '|*' } | ForEach-Object { Write-Host $_ }
}

function Add-Raw([string[]]$Lines) {
  Write-RawNoBom (Get-RawPath) $Lines -Append
}

function Show-SummaryLine([string]$Name, [string]$Verdict, [string]$Time, $Rc, $ProbeRc = $null, $ToolRc = $null) {
  # 2026-12-07 14:5x（Leader 裁决 K-GATE-4 方案②细化）：
  #   `rc=` 一律是**判定→rc 映射**（与 raw 汇总表的 rc 列同名同义）；
  #   探针自己的退出码单独以 `probeRc=` 打在同一行，**不再借用 `rc=`**。
  # 2026-12-21（本机验收缺陷修复）：原生工具退出码同理另立 `toolRc=` —— 它是**表示层**的值
  #   （`cargo test` 失败原生就是 101），不得占用 `rc=`，也不得进判定/自检。
  $line = '{0,-10} {1,-6} {2,-6} rc={3}' -f $Name, $Verdict, $Time, $Rc
  if ($null -ne $ProbeRc) { $line += ' probeRc=' + $ProbeRc }
  if ($null -ne $ToolRc) { $line += ' toolRc=' + $ToolRc }
  $line | Write-Host
}

# 执行一条命令（字符串，按 PowerShell 语义求值），落盘并记入汇总
function Invoke-Gate {
  param([string]$Name, [string]$Command, [string]$Note = '')

  Ensure-Raw
  Write-Host '------------------------------------------------------------'
  Write-Host "## stage: $Name"
  Write-Host "cmd: $Command"

  $t0 = Get-Date
  # 用 & 调用、2>&1 合并 stderr；Tee-Object 同时落盘
  $global:LASTEXITCODE = 0
  try {
    Invoke-Expression $Command 2>&1 | Tee-Object -FilePath $Log | Out-Null
    $toolRc = if ($LASTEXITCODE -ne $null) { $LASTEXITCODE } else { 0 }
  } catch {
    $_ | Out-String | Out-File -FilePath $Log -Encoding utf8
    $toolRc = 1
  }
  $secs = [int]((Get-Date) - $t0).TotalSeconds
  $verdict = if ($toolRc -eq 0) { 'PASS' } else { 'FAIL' }
  # 2026-12-21 修（事故：本机 2026-12-20 验收 `cargo test` 原生 rc=101 被判成"非法 FAIL rc"⇒ 强制 rc3）：
  #   **原生工具 rc 是表示层，判定 rc 是规范层，两者必须分开存** ——
  #     · 规范层（进 Summary 行 = raw 汇总表 rc 列 = stdout `rc=`）：PASS=>0、FAIL=>1；
  #       构建闸拒绝 4 / asserts 缺 -Exe 2 是既有行内特例（不是本次新增）；
  #     · 表示层（只进 raw 正文与 stdout 的 `toolRc=`）：cargo test=101、MSBuild、bash 127/137……
  #       各工具自有一套，**不参与判定、不进自检**。
  #   为什么不把 101 加进自检白名单：那等于让"表示层有多少种 rc"决定"判定层合法值"，
  #   下一个工具（MSBuild 1 / bash 137）还要再改一次尺子；归一化到 1 才是唯一稳定映射。
  #   注意方向：本次**只归一化表示层**，自检的合法集合 {1,2,4} 与"越界即自检失败"一字未放宽。
  $rc = if ($verdict -eq 'PASS') { 0 } else { 1 }
  [void]$script:Summary.Add("$Name|$verdict|${secs}s|$rc")

  $tail = @('（无输出）')
  if (Test-Path $Log) { $tail = @(Get-Content $Log -Tail 40) }
  if ($tail.Count -eq 0) { $tail = @('（无输出）') }

  Add-Raw @(
    '------------------------------------------------------------'
    "## stage: $Name"
    ''
    '```text'
    "PS> $Command"
    '```'
    $(if ($Note) { "> note: $Note"; '' } else { '' })
    "- 判定退出码（规范层）：**$rc** → **$verdict**"
    "- 原生工具退出码（表示层）：**$toolRc**$(if ($toolRc -ne $rc) { '（≠ 规范码；此处只作留痕，不参与判定与自检）' } else { '' })"
    "- 耗时：${secs}s"
    '- 尾部 40 行输出：'
    ''
    '```text'
  )
  Add-Raw $tail
  Add-Raw @('```', '')

  Show-SummaryLine $Name $verdict "${secs}s" $rc -ToolRc $toolRc
  return 0
}

function Invoke-Skip {
  param([string]$Name, [string]$Reason, [string]$Verdict = 'SKIP')
  Ensure-Raw
  [void]$script:Summary.Add("$Name|$Verdict|—|—")
  Add-Raw @(
    '------------------------------------------------------------'
    "## stage: $Name"
    ''
    "- 判定：**$Verdict**（未执行，不是通过）"
    "- 原因：$Reason"
    ''
  )
  Show-SummaryLine $Name $Verdict '—' '—'
}

function Test-CommandExists([string]$Exe) {
  return [bool](Get-Command $Exe -ErrorAction SilentlyContinue)
}

# ═══ 构建闸（2026-12-07 12:4x 加，事故驱动，Leader ④ 硬要求）═══
# 事故：2026-12-07 12:32 我（platform）用 `-Stage compare` 做负对照，误触发 `cargo build -p tl-cli`，
#       与 app-ide 的 `cargo test -p tl-cli` 抢同一个 target 锁（幸未抢到，未污染）。
# 根因不是"忘了规矩"，是**脚本里 compare 无条件先 build**，规矩只活在人的记忆里。
# 因此把规矩钉进入口：
#   - `TL_NO_BUILD=1` ⇒ 拒绝；
#   - `target\debug\.cargo-lock` 被**独占占用**（真尝试 Open 'None'，不看文件在不在）⇒ 拒绝。
# 拒绝 = **FAIL rc=4**：既不是通过，也不是 SKIP —— 它是一次明确的、要求人解除占用后重跑的失败。
function Test-TargetLockHeld {
  foreach ($rel in @('target\debug\.cargo-lock', 'target\.cargo-lock')) {
    $p = Join-Path $Root $rel
    if (-not (Test-Path $p)) { continue }
    try {
      $fs = [IO.File]::Open($p, 'Open', 'ReadWrite', 'None')
      $fs.Close()
    } catch {
      return $rel
    }
  }
  return ''
}

function Assert-CanBuild([string]$StageName) {
  $reasons = @()
  if ($env:TL_NO_BUILD -eq '1') { $reasons += '环境变量 `TL_NO_BUILD=1`（本轮明确禁止构建）' }
  $held = Test-TargetLockHeld
  if ($held) { $reasons += "target 锁被占用：``$(Join-Path $Root $held)``（有别的 cargo 正在构建，禁止并发抢锁）" }
  if ($reasons.Count -eq 0) { return $true }

  Ensure-Raw
  [void]$script:Summary.Add("$StageName|FAIL|—|4")
  # 现场还原三件套（Leader 2026-12-07 12:37 要求）：target 绝对路径 + 探测时刻 + 被拒 stage 名
  Add-Raw @(
    '------------------------------------------------------------'
    "## stage: $StageName"
    ''
    '- 判定：**FAIL（构建闸拒绝执行，rc=4）**'
    "- 原因：$($reasons -join '；')"
    "- 被拒 stage：**$StageName**"
    "- target 目录（绝对路径）：``$(Join-Path $Root 'target')``"
    "- 锁文件探测：``$(Join-Path $Root 'target\debug\.cargo-lock')`` / ``$(Join-Path $Root 'target\.cargo-lock')``"
    "- 探测时刻（本机 +08:00）：$((Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))；UTC：$(Now-Utc)"
    "- `TL_NO_BUILD` 当前值：``$($env:TL_NO_BUILD)``"
    '- 锁判定方式：对 `.cargo-lock` 做 `[IO.File]::Open(..., ''ReadWrite'', ''None'')` 尝试独占打开，'
    '  打开失败 ⇒ 判定被占用。**文件存在 ≠ 被占用**（cargo 的空锁文件会留在磁盘上）。'
    '- 说明：本 stage 会触发 `cargo build`/`cargo test`。**被拒 ≠ 通过、也 ≠ SKIP**；'
    '  它是一次明确的失败，必须由人解除占用（或去掉 `TL_NO_BUILD`）后重跑。'
    '- 参考：2026-12-07 12:32 的事故就是"compare 无条件先 `cargo build -p tl-cli`"，与 app-ide 抢锁。'
    ''
  )
  Show-SummaryLine $StageName 'FAIL' '—' 4
  Write-Host "!! 构建闸拦截：$StageName —— $($reasons -join '；')"
  return $false
}

function Invoke-Deps {
  Ensure-Raw
  Write-Host '== 前置依赖检查（只检查，不安装）=='
  $missing = 0
  $rows = New-Object System.Collections.ArrayList
  # 逐项都写 实际版本 —— "找到了"和"版本够"是两件事
  $checks = @(
    @{ Name = 'cargo';   Exe = 'cargo';   Args = '-V';        Req = '>=1.78（Cargo.lock v4 格式）' },
    @{ Name = 'rustc';   Exe = 'rustc';   Args = '-V';        Req = '>=1.78' },
    @{ Name = 'rustfmt'; Exe = 'rustfmt'; Args = '-V';        Req = '随 stable toolchain' },
    @{ Name = 'cmake';   Exe = 'cmake';   Args = '--version'; Req = 'hdf5-metno 静态构建需要' },
    @{ Name = 'cc(cl)';  Exe = 'cl';      Args = '';          Req = 'MSVC C/C++ 编译器' },
    @{ Name = 'node';    Exe = 'node';    Args = '-v';        Req = '>=18（compare / gui 需要）' }
  )
  foreach ($c in $checks) {
    $found = Test-CommandExists $c.Exe
    $ver = '未找到'
    if ($found) {
      if ($c.Args) {
        try { $ver = [string](& $c.Exe $c.Args 2>&1 | Select-Object -First 1) } catch { $ver = '（可取到可执行文件但无法取得版本）' }
      } else {
        $ver = '（该命令无版本开关，仅确认存在）'
      }
    } else { $missing++ }
    $state = '缺失'; if ($found) { $state = '找到' }
    [void]$rows.Add("| $($c.Name) | $state | $ver | $($c.Req) |")
    if ($found) { Write-Host ("  [OK]   {0,-10} {1}" -f $c.Name, $ver) }
    else { Write-Host ("  [MISS] {0,-10} {1}" -f $c.Name, $c.Req) }
  }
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
  $b = Resolve-Browser
  if ($b) {
    [void]$rows.Add("| browser | 找到 | $b | gui 步骤需要 |")
    Write-Host ("  [OK]   {0,-10} {1}" -f 'browser', $b)
  } else {
    [void]$rows.Add('| browser | 缺失 | 未找到 Chrome/Edge | gui 步骤会判 SKIP/FAIL |')
    Write-Host ("  [MISS] {0,-10} {1}" -f 'browser', '未找到 Chrome/Edge（gui 步骤会判 SKIP）')
  }
  Write-Host ''
  Write-Host "缺失项计数：$missing（缺失不等于门禁失败，但相关 stage 会 FAIL/SKIP）"

  # 明细必须落盘：deps 的用途就是解释"后面的 stage 为什么跑不了"
  $lines = @('', '## stage: deps（前置依赖明细——缺失项正是后续 stage FAIL/SKIP 的原因）', '',
             '| 检查项 | 结果 | 实际 | 要求 |', '|---|---|---|---|')
  $lines += $rows
  $lines += ''
  $lines += "> 缺失项计数：$missing（缺失 ≠ 门禁失败，但相关 stage 会 FAIL/SKIP）"
  $lines += ''
  Add-Raw $lines

  [void]$script:Summary.Add('deps|INFO|—|—')
}

function Resolve-Browser {
  $cands = @()
  if ($Browser) { $cands += $Browser }
  $cands += @(
    'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe',
    'C:/Program Files/Microsoft/Edge/Application/msedge.exe',
    'C:/Program Files/Google/Chrome/Application/chrome.exe',
    'C:/Program Files (x86)/Google/Chrome/Application/chrome.exe'
  )
  foreach ($p in $cands) { if ($p -and (Test-Path $p)) { return $p } }
  return ''
}

function Invoke-Fmt   { Invoke-Gate 'fmt'   'cargo fmt --all -- --check' }
# fmt 只跑 rustfmt --check（读源码，不编、不碰 target 锁），故不设构建闸；
# check / layers / test / compare 都会触发 cargo 构建，一律先过构建闸。
function Invoke-Check {
  if (-not (Assert-CanBuild 'check')) { return }
  Invoke-Gate 'check' 'cargo check --workspace'
}
function Invoke-Layers {
  if (-not (Assert-CanBuild 'layers')) { return }
  Invoke-Gate 'layers' 'cargo run -p xtask -- layers' `
    '期望含「13 manifests, 54 dependency edges checked」与「layering invariants hold」；边数≠54 说明依赖已变，需与 docs/facts.md 对账'
}
# 只跑本轮 P1-1 的 demo 断言（unit test，位于 crates/tl-commands/src/lib.rs）：
#   cargo test -p tl-commands demo_reports_have_expected_shape -- --exact
function Get-EffectiveTestJobs {
  # 2026-12-07 15:3x（任务 TL-GATE-TEST-JOBS）：test 阶段并发度解析。
  #   优先级：-TestJobs > 0 优先；否则用兼容别名 -Jobs（默认 1）。
  #   默认 1 = 串行：实测 2026-12-07 15:00–15:2x，`cargo test --workspace` 带 5 个 test bin 并行链接，
  #   每个 PDB 1.1–1.27 GB，16 GB 内存打到剩 ~400 MB、链接阶段长时间无产物更新。
  #   那是"门禁自己把机器压死"，会直接制造 INC/超时 ⇒ 等于用环境问题污染证据，故把稳态做进默认值。
  if ($TestJobs -gt 0) { return $TestJobs }
  if ($Jobs -gt 0) { return $Jobs }
  return 1
}
function Get-TestJobsNote {
  # note 会同时进 raw（`> note:`）与 stdout 的 cmd 行，保证"用了多少并发"可回溯，不许静默。
  $eff = Get-EffectiveTestJobs
  $note = "JOBS=$eff"
  if ($eff -le 1) {
    $note += "（默认串行：一次只链接一个 test bin，内存≈单份 PDB）"
  } else {
    $note += "（**显式并行 $eff**：多个 test bin 会并行链接，单份 PDB 1.1–1.27 GB，16 GB 机器极易被打穿"
    $note += "；2026-12-07 15:00–15:2x 实测 5 bin 并行链接时内存剩余 ~400 MB、长时间无产物更新 ⇒ 若本 stage 出现 INC/超时，先降到 1 再判结论）"
  }
  if ($TestJobs -gt 0 -and $script:JobsExplicit -and $TestJobs -ne $Jobs) {
    $note += "；⚠ 参数冲突：-Jobs=$Jobs 与 -TestJobs=$TestJobs 同时给出，按 -TestJobs=$TestJobs 执行"
  }
  return $note
}
function Invoke-Test {
  if (-not (Assert-CanBuild 'test')) { return }
  $eff = Get-EffectiveTestJobs
  $note = Get-TestJobsNote
  $cmd = "cargo test --workspace -j $eff"
  if ($ExcludeDesktop) {
    $cmd = "cargo test --workspace --exclude tl-desktop -j $eff"
    $note += '；**已显式排除 tl-desktop**（-ExcludeDesktop）：该 crate 依赖 webkit2gtk pkg-config（Linux）/ WebView2（Windows），缺件会中断整个 workspace 测试。排除不等于通过。'
  }
  Invoke-Gate 'test' $cmd $note
}

function Invoke-Compare {
  # 注意顺序：构建闸必须**先于** node 探测，否则"缺 node 本应 SKIP"的场景会先撞上 cargo build。
  # （这正是 2026-12-07 12:32 事故的形态：-Stage compare 无条件 `cargo build -p tl-cli`。）
  if (-not (Assert-CanBuild 'compare')) { return }
  if (-not (Test-CommandExists 'node')) {
    Invoke-Skip 'compare' '未找到 node，对拍未执行（不等于通过）'
    return
  }
  if ($NoMatlab) {
    Invoke-Gate 'compare' 'cargo build -p tl-cli; if ($LASTEXITCODE -eq 0) { node tests/toolbox_compare.mjs --no-matlab }' `
      '仅跑 TensorLab 侧（无 MATLAB）；用例数见输出，勿手写'
  } else {
    Invoke-Gate 'compare' 'cargo build -p tl-cli; if ($LASTEXITCODE -eq 0) { node tests/toolbox_compare.mjs }' `
      '需本机 MATLAB R2026a（默认路径 D:/Program Files/MATLAB/R2026a/bin/matlab.exe）'
  }
}
# GUI 门禁的"不静默通过"约定：缺 node / 缺浏览器 / -Browser 路径不存在 / 脚本缺失
# 一律走 Invoke-Skip 记 SKIP 并写明原因（汇总表显示 SKIP，不是 PASS）。
function Invoke-Gui {
  $script = 'apps/tl-desktop/ui/tests/gui_smoke.mjs'
  if (-not (Test-Path $script)) { Invoke-Skip 'gui' "未找到 $script"; return }
  if (-not (Test-CommandExists 'node')) { Invoke-Skip 'gui' '未找到 node（需 >=18），GUI 断言未执行（不等于通过）'; return }
  $b = Resolve-Browser
  if (-not $b) { Invoke-Skip 'gui' '未找到 Chrome/Edge 可执行文件（用 -Browser <path> 指定）；未执行 ≠ 通过'; return }
  # 版本单源（P1-4b）：gui_smoke.mjs 强制要求 --expected-version / TL_EXPECTED_VERSION，
  # 缺失即退出 1。与 Rust 侧的 env!("CARGO_PKG_VERSION") 一致，这里从根 Cargo.toml 的
  # [workspace.package] version 解析（tl-desktop 用 version.workspace = true），
  # 解析失败一律 SKIP 并写明原因，绝不写死版本号。
  $cargoToml = Join-Path $Root 'Cargo.toml'
  $ver = ''
  if (Test-Path $cargoToml) {
    $inWsPkg = $false
    foreach ($line in (Get-Content $cargoToml)) {
      if ($line -match '^\s*\[workspace\.package\]') { $inWsPkg = $true; continue }
      if ($inWsPkg -and $line -match '^\s*\[') { break }
      if ($inWsPkg -and $line -match '^\s*version\s*=\s*"([^"]+)"') { $ver = $Matches[1]; break }
    }
  }
  if (-not $ver) { Invoke-Skip 'gui' '无法从根 Cargo.toml [workspace.package] 解析 version，未执行 ≠ 通过'; return }
  $env:TL_EXPECTED_VERSION = $ver
  Invoke-Gate 'gui' "node $script --browser `"$b`" --expected-version $ver" "真实 index.html + 无头浏览器 + CDP；期望版本 $ver（源自 Cargo.toml）；断言条数见输出"
}

# ---------------------------------------------------------------------------
# asserts：只读断言门禁（不改源码、不建二进制）
#
# 判据（由 Leader 2026-12-07 11:04 定，按**行为**判、不按任务状态判）：
#   `crates/tl-kernel/tests/k2_scalar_colon.rs` 里仍存在 `real(v)` + `imag(v)` 的**绕开形态**
#   且当前二进制上 `fprintf('%d',1+2i)` **仍然报错**（= PRINTF-G 语义未生效）
#   => 判 FAIL「断言恢复过早」（实现还没修好就把绕开改回原形态，等于把缺陷藏起来）。
# 反向：绕开形态仍在 + 二进制已能打实部 => PASS（等实现落地后再恢复断言，不算过早）。
# 未传 -Exe => FAIL「未指定二进制，检查未执行」，**不回落默认 exe**、不静默跳过。
# ---------------------------------------------------------------------------
function Invoke-Asserts {
  $name = 'asserts'
  Ensure-Raw
  Write-Host '------------------------------------------------------------'
  Write-Host '## stage: asserts（只读：k2_scalar_colon 断言是否恢复过早）'

  $testFile = 'crates/tl-kernel/tests/k2_scalar_colon.rs'
  $exeRaw = $Exe
  $exePath = $Exe
  if ($exePath -and -not [System.IO.Path]::IsPathRooted($exePath)) {
    $exePath = Join-Path $Root $exePath
  }

  if (-not $exeRaw -or -not (Test-Path $exePath)) {
    [void]$script:Summary.Add("$name|FAIL|—|2")
    Add-Raw @(
      '------------------------------------------------------------'
      "## stage: $name"
      ''
      '- 判定：**FAIL（检查未执行，不是通过）**'
      '- 原因：**未指定二进制（`-Exe`）或路径不存在**。按约定**不得回落到任何默认 exe** ——'
      '  默认 exe 可能处于修复前/修复后不同状态，回落到它等于让门禁说谎。'
      "- 传入值：``'$exeRaw'``；解析后：``'$exePath'``"
      ''
      '```text'
      'PS> powershell -ExecutionPolicy Bypass -File tools/gates.ps1 -Stage asserts -Exe <path-to-tensorlab.exe>'
      '```'
      ''
    )
    Show-SummaryLine $name 'FAIL' '—' 2
    return
  }

  # 二进制身份必须回显：门禁结果要能绑定到"具体哪一颗 exe"
  $item = Get-Item $exePath
  $sha = ''
  try { $sha = (Get-FileHash -Algorithm SHA256 -Path $exePath).Hash } catch { $sha = '（取 SHA-256 失败）' }
  $sizeB = $item.Length
  $mt = $item.LastWriteTimeUtc.ToString('yyyy-MM-dd HH:mm:ss') + ' UTC'
  $mtLocal = $item.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss') + ' +08:00'

  # ── exe 台账查表（Leader 2026-12-07 12:53 要求）──────────────────────────
  # 缘起：同一轮里已经出现 3 种树状态的 exe，光靠 SHA 只能证明"是同一颗"，
  #       证明不了"这颗里有哪些补丁、哪些未验证"。所以 -Exe 的语义从"回显 sha/mtime"
  #       升级为"回显该 sha 在台账里的树状态"；**台账里查不到 / 树状态未登记 ⇒ INCONCLUSIVE(rc=3)**，
  #       不许静默把它当合法输入。
  $ledgerRel = 'docs/testing/exe-ledger.md'
  $ledgerPath = Join-Path $Root $ledgerRel
  $ledgerFound = $false
  $ledgerOwner = ''
  $ledgerCmd = ''
  $ledgerTree = ''
  $ledgerFrozen = ''
  if ($sha -match '^[0-9A-Fa-f]{64}$' -and (Test-Path $ledgerPath)) {
    foreach ($line in (Get-Content $ledgerPath -Encoding UTF8)) {
      if ($line -notmatch '^\s*\|') { continue }
      $cells = @($line.Trim().Trim('|').Split('|') | ForEach-Object { $_.Trim() })
      if ($cells.Count -lt 7) { continue }
      $c0 = ($cells[0] -replace '`', '').Trim().ToUpper()
      if ($c0 -eq $sha.ToUpper()) {
        $ledgerFound = $true
        $ledgerOwner = $cells[3]
        $ledgerCmd = $cells[4]
        $ledgerTree = $cells[5]
        $ledgerFrozen = $cells[6]
        break
      }
    }
  }
  # 树状态是否"已知"：**显式枚举 + fail-closed**（2026-12-07 14:2x，自曝缺陷后按 Leader 单 TL-GATE-UNKNOWN-FAILCLOSED 修）
  # 旧实现（有缺陷，fail-OPEN）：`$ledgerTree -notmatch '未登记|未知'` —— 只是**两个中文词的黑名单**，
  #   于是 `UNKNOWN·未验证`、`UNVERIFIED`、`TBD`、`?` 全被当成"已知"，台账明明写着未验证、门禁却放行。
  # 新实现：任一"不确定标记"出现即判未知（fail-closed）；**空树状态**同样未知。
  # 注意：这是"宁可判没查成"的方向；新增写法时把它加进本列表，**不要**改回黑名单。
  $unkMarkers = @('unknown', 'unverified', '未验证', '未登记', '未知', 'tbd', '?')
  $ledgerTreeLower = if ($ledgerTree) { $ledgerTree.ToLowerInvariant() } else { '' }
  $ledgerTreeHits = @($unkMarkers | Where-Object { $ledgerTreeLower.Contains($_) })
  $ledgerTreeKnown = $ledgerFound -and ($ledgerTree -ne '') -and ($ledgerTreeHits.Count -eq 0)

  # 1) 断言形态（只读文本扫描）
  $realLines = New-Object System.Collections.ArrayList
  $imagLines = New-Object System.Collections.ArrayList
  $fileExists = Test-Path $testFile
  if ($fileExists) {
    $ln = 0
    # 必须 -Encoding UTF8：PowerShell 5.1 的 Get-Content 默认按 ANSI(936) 读，
    # UTF-8 中文的续字节会被当 936 前导字节吞掉换行 => **行号错位、行内容粘连**（本门禁实测踩过：本来在 111 行报成 88 行）
    foreach ($line in (Get-Content $testFile -Encoding UTF8)) {
      $ln++
      if ($line -match 'real\(v\)') { [void]$realLines.Add($ln) }
      if ($line -match 'imag\(v\)') { [void]$imagLines.Add($ln) }
    }
  }
  $hasAssertForm = ($realLines.Count -gt 0) -and ($imagLines.Count -gt 0)

  # 2) 行为探针：fprintf('%d',1+2i)
  $probe = Join-Path ([System.IO.Path]::GetTempPath()) ("tl-printf-complex-{0}.m" -f $PID)
  $probeSrc = "fprintf('%d',1+2i);`n"
  [System.IO.File]::WriteAllText($probe, $probeSrc, (New-Object System.Text.UTF8Encoding($false)))
  $probeOut = ''
  $probeRc = 0
  try {
    $probeOut = (& $exePath run $probe 2>&1 | Out-String)
    $probeRc = if ($LASTEXITCODE -ne $null) { $LASTEXITCODE } else { 0 }
  } catch {
    $probeOut = ($_ | Out-String)
    $probeRc = 1
  }
  $probeErrored = ($probeRc -ne 0) -or ($probeOut -match 'expected numeric argument') -or ($probeOut -match '(?i)\berror\b')
  $probeTail = ($probeOut -replace "`r", ' ' -replace "`n", ' ').Trim()
  if ($probeTail.Length -gt 300) { $probeTail = $probeTail.Substring(0, 300) + '…' }

  # 3) 判定
  $verdict = 'INFO'
  $reason = ''
  # 树状态判定的人读文本（写进 raw，便于审计"为什么判已知/未知"）
  $treeVerdictText = if (-not $ledgerFound) { '—（台账无该 SHA 的行）' }
    elseif ($ledgerTreeHits.Count -gt 0) { '**未知（fail-closed）**：命中 `' + ($ledgerTreeHits -join '`, `') + '`' }
    elseif ($ledgerTree -eq '') { '**未知**：树状态为空' }
    else { '**已知**：未命中任何不确定性标记' }
  if (-not $ledgerFound) {
    $verdict = 'INCONCLUSIVE'
    $reason = '**该 SHA 未登记在 ``docs/testing/exe-ledger.md``** —— 二进制来路不明（不知道对应哪棵树、含哪些未验证补丁），按规矩**不得作为门禁证据**，故判 INCONCLUSIVE（不是通过、也不是失败）'
  } elseif (-not $ledgerTreeKnown) {
    $verdict = 'INCONCLUSIVE'
    $hitText = if ($ledgerTreeHits.Count -gt 0) { '命中不确定性标记：**' + ($ledgerTreeHits -join '`, `') + '**' } else { '树状态为空' }
    $reason = "**该 SHA 在台账里有行，但「树状态」不足以判定为已知**（$hitText）—— 台账写明含未验证/未确定项，按 fail-closed 规矩**不可作为证据承载物**，故判 INCONCLUSIVE（不是通过、也不是失败）"
  } elseif (-not $fileExists) {
    $verdict = 'INFO'; $reason = "测试文件不存在（``$testFile``），本检查不适用（不算通过）"
  } elseif (-not $hasAssertForm) {
    $verdict = 'INFO'; $reason = '断言已恢复为直接写复数（文件中不再出现 `real(v)`+`imag(v)` 绕开形态），本检查不适用（不算通过）'
  } elseif ($probeErrored) {
    $verdict = 'FAIL'
    $reason = '**断言恢复过早**：`k2_scalar_colon.rs` 仍是 `real(v)`/`imag(v)` 绕开形态，但当前二进制上 `fprintf(''%d'',1+2i)` **仍然报错**（PRINTF-G 语义未生效）=> 此时把断言改回原形态会掩盖缺陷'
  } else {
    $verdict = 'PASS'
    $reason = '绕开形态仍在，但当前二进制已能 `%d` 处理复数 => 实现已落地；断言可以恢复（恢复动作本身不属本门禁）'
  }

  if ($verdict -eq 'FAIL') { [void]$script:Summary.Add("$name|FAIL|—|1") }
  elseif ($verdict -eq 'INCONCLUSIVE') { [void]$script:Summary.Add("$name|INCONCLUSIVE|—|3") }
  else { [void]$script:Summary.Add("$name|$verdict|—|0") }

  Add-Raw @(
    '------------------------------------------------------------'
    "## stage: $name"
    ''
    "- 判定：**$verdict**"
    "- 原因：$reason"
    ''
    '| 项 | 值 |'
    '|---|---|'
    "| 二进制 | ``$exePath`` |"
    "| SHA-256 | ``$sha`` |"
    "| 字节 | $sizeB |"
    "| mtime（本机） | $mtLocal |"
    "| mtime（UTC） | $mt |"
    "| 台账登记 | $(if ($ledgerFound) { '**已登记**' } else { '**未登记**（连行都没有）' }) |"
    "| 台账 §产出方 | $(if ($ledgerFound) { $ledgerOwner } else { '—' }) |"
    "| 台账 §产出命令 | $(if ($ledgerFound) { $ledgerCmd } else { '—' }) |"
    "| 台账 §树状态 | $(if ($ledgerFound) { $ledgerTree } else { '—' }) |"
    "| 树状态判定 | $treeVerdictText |"
    "| 台账 §固化副本 | $(if ($ledgerFound) { $ledgerFrozen } else { '—' }) |"
    "| 台账文件 | ``$ledgerRel`` |"
    "| 断言文件 | ``$testFile``（存在：$fileExists） |"
    "| ``real(v)`` 行号 | $(if ($realLines.Count) { ($realLines -join ', ') } else { '（无）' }) |"
    "| ``imag(v)`` 行号 | $(if ($imagLines.Count) { ($imagLines -join ', ') } else { '（无）' }) |"
    "| 探针脚本 | ``fprintf('%d',1+2i);`` |"
    "| 探针退出码 | $probeRc |"
    "| 探针输出（前 300 字） | ``$probeTail`` |"
    ''
    '> 判据按**行为**判、不按任务状态判：任务状态会滞后，按状态判会误报。'
    ''
    "> **交叉验证声明（必读）**：本次判定基于 ``exe SHA=$sha``（mtime（本机）$mtLocal）。"
    '> 本门禁**只观测该 exe 的实际行为**，与该 exe **是否包含 `TL-FIX-PRINTF-G`（`%g`/`%d` 复数）修复未做任何交叉验证**。'
    '> **树状态以 `docs/testing/exe-ledger.md` 的登记为准，不以上面这句推测为准**：该表的「产出方 / 产出命令 / 树状态」三元组缺一，'
    '> 这颗 exe 就不配当证据（缺则本门禁已判 INCONCLUSIVE）。'
    '> **并且：即使台账写着"含 P7/L8"，那些补丁在本轮仍可能是"未验证"状态** —— 不得把这颗 exe 的结果读成"某个单一修复单独生效后的结果"。'
    '> => **不要把这个"红/绿"当成"当前源码的结论"**：换了 exe 就要重跑；拿旧 exe 的绿当新代码的绿是无效证据。'
    '> 权威做法：跑 `asserts` 时传 `TL-FULL-FROZEN-RERUN` 冻结的那颗 exe（`target\artifacts\` 下的固化副本），并在报告里同时粘贴 SHA 与 mtime。'
    '> 注意：`target\debug\tensorlab.exe` **不是固化副本**，随时可能被重建或被 `cargo clean` 删掉；依赖它之前先要构建方固化到 `target\artifacts\`。'
    ''
    '> 平台说明：本 stage 目前**仅在 `tools/gates.ps1`（Windows）实现**；`tools/gates.sh`（Linux/CI）**尚未同步** —— CI 侧不要以为已有此门禁。'
    ''
  )
  Remove-Item -Path $probe -ErrorAction SilentlyContinue
  # `rc=` 用**判定→rc 映射**（与 raw 表 rc 列同源同义）；探针退出码单独打 `probeRc=`。
  $verdictRc = if ($verdict -eq 'FAIL') { 1 } elseif ($verdict -eq 'INCONCLUSIVE') { 3 } else { 0 }
  Show-SummaryLine $name $verdict '—' $verdictRc $probeRc
}

function Write-Summary {
  Ensure-Raw
  $lines = @('', '## 汇总表', '', '| stage | 判定 | 耗时 | 退出码 |', '|---|---|---|---|')
  foreach ($row in $script:Summary) {
    $p = $row.Split('|')
    $lines += "| $($p[0]) | $($p[1]) | $($p[2]) | $($p[3]) |"
  }

  # —— 结论裁定（2026-12-07 12:3x platform 改，Leader 硬红线）——
  # 旧行为（有缺陷）：SKIP 不是 FAIL，所以 `0 FAIL / n SKIP` 退出码仍是 0 => 汇总表看起来"通过"。
  # 这就是门禁在说谎：环境残缺时自动放行。
  # 新语义：SKIP 一律使整体结论降级为 INCONCLUSIVE 且 rc=3（≠0）。
  #   PASS      = 至少一个 stage PASS，且 0 FAIL、0 SKIP
  #   FAIL      = 有 FAIL（rc=1）
  #   INCONCLUSIVE = 0 FAIL 但有 SKIP，或一个 PASS 都没有（rc=3）
  #   INFO 行（deps 明细）不计入任何计数，只作解释。
  $cnt = @{ PASS = 0; FAIL = 0; SKIP = 0; INFO = 0; INCONCLUSIVE = 0 }
  $unknown = New-Object System.Collections.ArrayList
  foreach ($row in $script:Summary) {
    $p = $row.Split('|')
    $v = $p[1]
    if ($cnt.ContainsKey($v)) { $cnt[$v]++ }
    else {
      # 任何不在已知集合里的判定值（历史的 BLOCKED、将来别人新加的值）**不得**被静默当"非失败"：
      # 计入未定桶，并在这里点名，让汇总表能看出"是哪种未知值在放行"。
      $cnt.SKIP++
      [void]$unknown.Add("$($p[0])=$v")
    }
  }
  $verdictAll = 'PASS'
  $rcAll = 0
  if ($cnt.FAIL -gt 0) { $verdictAll = 'FAIL'; $rcAll = 1 }
  elseif ($cnt.INCONCLUSIVE -gt 0 -or $cnt.SKIP -gt 0 -or $cnt.PASS -eq 0) { $verdictAll = 'INCONCLUSIVE'; $rcAll = 3 }

  # —— 判定/rc 一致性自检（2026-12-07 14:5x 按 Leader 裁决 K-GATE-4 细化落地）——
  # 不变量：**「判定 → rc」必须落在下表内**，且 stdout 的 `rc=` 与 raw 表的 rc 列同源同义。
  #   PASS=>0  FAIL=>1  INCONCLUSIVE=>3  SKIP=>—  INFO=>—
  # 行内特例（§10 方案 b，**不算违例**）：FAIL 行的 rc 允许 4（构建闸拒绝）/ 2（asserts 未传 -Exe），此时进程码仍为 1。
  # 任何越界 => 门禁自身故障 => 强制判 INCONCLUSIVE(rc=3) 并在 raw/stdout 打 `GATE-SELFCHECK-FAIL:`（可 grep）。
  # 这条存在的意义：K-GATE-4 就是"同一个 `rc=` 打了两个不同的量"，只靠人眼发现不了，必须让脚本自己拒绝输出歧义结论。
  # 2026-12-21：本自检的**判据一字未改**（合法集合仍是 FAIL⊂{1,2,4}）。改的是喂给它的值——
  #   Invoke-Gate 现在存**规范判定码**（FAIL=>1），原生工具 rc（cargo test=101 等）单列为 `toolRc=`。
  #   旧行为把 101 判成"越界"，于是一次真实的红被钉成 INCONCLUSIVE(rc=3)：那是用表示层污染判定层。
  $rcMap = @{ 'PASS' = '0'; 'FAIL' = '1'; 'INCONCLUSIVE' = '3'; 'SKIP' = '—'; 'INFO' = '—' }
  $violations = New-Object System.Collections.ArrayList
  foreach ($row in $script:Summary) {
    $p = $row.Split('|')
    if ($p.Count -lt 4) { [void]$violations.Add("格式坏行：$row"); continue }
    $v = $p[1]; $r = $p[3]
    if ($v -eq 'FAIL') {
      if (@('1', '2', '4') -notcontains $r) { [void]$violations.Add("$($p[0]): FAIL 的 rc=$r 不在 {1,2,4}") }
    } elseif ($rcMap.ContainsKey($v)) {
      if ($rcMap[$v] -ne $r) { [void]$violations.Add("$($p[0]): $v 的 rc=$r，应为 $($rcMap[$v])") }
    } else {
      [void]$violations.Add("$($p[0]): 未知判定值 '$v'")
    }
  }
  if ($violations.Count -gt 0) { $verdictAll = 'INCONCLUSIVE'; $rcAll = 3 }
  # raw 落盘健康闸（2026-12-07 14:5x，Leader 要求）：写失败/读回为空 => 结论不可接受。
  # 依据：「错误判定至少能被质疑，缺失的证据连被质疑的机会都没有」—— 没有 raw 的结论一律不得引用。
  if ($script:RawSick) { $verdictAll = 'INCONCLUSIVE'; $rcAll = 3 }


  # —— 行内退出码细分：**不传播，但必须可机读**（2026-12-07 13:3x 按 Leader 裁决 (b) 落地）——
  # 已核事实：有 FAIL 时整体退出码**恒为 1**；行内 rc=4（构建闸拒绝）与 rc=2（asserts 未传 -Exe）
  # **不会**出现在进程退出码里。若不额外给标记，"构建闸拦截"与"普通 FAIL"在 CI 眼里无法区分，
  # 将来想"只对构建闸告警、不因普通 FAIL 阻塞"只能一律放行或一律阻塞 —— 那是又一次口径事故。
  # 因此：raw 与 stdout 各输出一行**固定关键字**（改名即破坏 CI 契约）：
  #   BUILD-GATE-BLOCKED : <stage,...>   行内 rc=4
  #   EXE-REQUIRED       : <stage,...>   行内 rc=2
  $rc4 = New-Object System.Collections.ArrayList
  $rc2 = New-Object System.Collections.ArrayList
  foreach ($row in $script:Summary) {
    $p = $row.Split('|')
    if ($p.Count -lt 4) { continue }
    if ($p[3] -eq '4') { [void]$rc4.Add($p[0]) }
    elseif ($p[3] -eq '2') { [void]$rc2.Add($p[0]) }
  }

  $lines += ''
  $lines += '### 结论计数（**SKIP 是一等列，不是脚注**）'
  $lines += ''
  $lines += '| 结论 | PASS | FAIL | SKIP | INCONCLUSIVE | INFO | 整体退出码 |'
  $lines += '|---|---:|---:|---:|---:|---:|---:|'
  $lines += "| **$verdictAll** | $($cnt.PASS) | $($cnt.FAIL) | $($cnt.SKIP) | $($cnt.INCONCLUSIVE) | $($cnt.INFO) | $rcAll |"
  if ($unknown.Count -gt 0) {
    $lines += ''
    $lines += "> **未定判定（不在 PASS/FAIL/SKIP/INCONCLUSIVE/INFO 内，已按未定计）**：$($unknown -join '；')"
    $lines += '> 这一行存在的意义：历史的 `BLOCKED` 就是从这里溜过去、被算成"非失败"的。新增任何判定值时，必须同时更新本段归类。'
  }
  if ($violations.Count -gt 0) {
    $lines += ''
    $lines += "> **GATE-SELFCHECK-FAIL**: $($violations -join '；')"
    $lines += '> 判定→rc 越界（或判定值未知）⇒ **门禁自身故障** ⇒ 强制 INCONCLUSIVE(rc=3)。**以上计数表未反映这次强制降级，以本行为准。**'
    $lines += '> 处置：修 `tools/gates.ps1` 的判定/rc 映射；**不得**为了跑绿而放宽或删除本自检（那就是改尺子）。'
  }
  $lines += ''
  if ($verdictAll -eq 'INCONCLUSIVE') {
    $lines += "> [STOP] **本次整体结论 = INCONCLUSIVE，不是通过**：SKIP **$($cnt.SKIP)** 个、INCONCLUSIVE **$($cnt.INCONCLUSIVE)** 个。"
    $lines += '> 「0 FAIL / n SKIP」**不等于绿** —— 未执行的检查不能算通过，也不能算失败，只能是未定。'
    $lines += '> 要拿到 PASS，必须让这些 stage 真正跑起来（补前置件），或由人显式裁掉并留痕。'
    $lines += ''
  }

  $head = Get-GitHead
  $lines += ''
  # 行内 rc 细分标记（可 grep；CI 依赖这几个关键字，改名属破坏性变更）
  if ($rc4.Count -gt 0) {
    $lines += "> **BUILD-GATE-BLOCKED**: $($rc4 -join ',') —— 该 stage 被**构建闸拒绝**（行内 rc=4）。"
    $lines += '> rc=4 **仅作行内标记，不体现在进程退出码**（有 FAIL 时整体退出码恒为 1）；CI 若需"只对构建闸告警、不因普通 FAIL 阻塞"，按本行判别。'
  }
  if ($rc2.Count -gt 0) {
    $lines += "> **EXE-REQUIRED**: $($rc2 -join ',') —— 该 stage **未传 `-Exe`**（行内 rc=2，按口径不回落默认 exe）。"
    $lines += '> rc=2 **仅作行内标记，不体现在进程退出码**（同上，整体恒为 1）。'
  }
  $lines += ''
  $lines += '> 判定口径：PASS = 退出码 0；FAIL = 退出码非 0（原文见上）；**SKIP = 前置缺件未执行 => 整体降级为 INCONCLUSIVE（rc=3）**。'
  $lines += '> 本表的「退出码」列是**规范判定码**（PASS=>0 / FAIL=>1 / INC=>3 / SKIP·INFO=>—）；'
  $lines += '> 原生工具退出码（如 `cargo test` 的 101）单列在各 stage 正文的「原生工具退出码（表示层）」与该行 stdout 的 `toolRc=`，**不参与判定**。'
  $lines += '> 即：**SKIP 一律不得等同于通过**；`0 FAIL` 只有在 `0 SKIP` 时才等于通过。'
  $lines += "> 生成时间：$(Now-Utc)；运行 ID：$($script:RunId)；仓库 HEAD：$head"
  $lines += "> 未提交改动数：$(Get-DirtyCount)（本文件为追加模式，以上为本次运行）"
  $lines += ''
  Add-Raw $lines

  Write-Host ''
  Write-Host "=== 汇总（同时已写入 $RawOut）==="
  Write-Host ('{0,-10} {1,-13} {2,-6} {3}' -f 'stage', '判定', '耗时', '退出码')
  foreach ($row in $script:Summary) {
    $p = $row.Split('|')
    Write-Host ('{0,-10} {1,-13} {2,-6} rc={3}' -f $p[0], $p[1], $p[2], $p[3])
  }
  Write-Host ''
  Write-Host ("=== 结论：{0} ｜ PASS={1} FAIL={2} SKIP={3} INCONCLUSIVE={4} INFO={5} ｜ 整体退出码={6} ===" -f $verdictAll, $cnt.PASS, $cnt.FAIL, $cnt.SKIP, $cnt.INCONCLUSIVE, $cnt.INFO, $rcAll)
  if ($rc4.Count -gt 0) { Write-Host "BUILD-GATE-BLOCKED: $($rc4 -join ',')  (行内 rc=4；整体退出码仍为 $rcAll，rc=4 不进进程退出码)" }
  if ($rc2.Count -gt 0) { Write-Host "EXE-REQUIRED: $($rc2 -join ',')  (行内 rc=2；整体退出码仍为 $rcAll，rc=2 不进进程退出码)" }
  if ($violations.Count -gt 0) { Write-Host "GATE-SELFCHECK-FAIL: $($violations -join '；')  (判定→rc 越界 ⇒ 门禁自身故障 ⇒ 强制 INCONCLUSIVE，整体退出码=$rcAll)" }
  if ($verdictAll -eq 'INCONCLUSIVE') {
    Write-Host "!! 未定项：SKIP=$($cnt.SKIP)、INCONCLUSIVE=$($cnt.INCONCLUSIVE) => 本次不构成通过"
  }
  return $rcAll
}

# 每次运行都先落"本次运行"分隔与 preflight（环境/版本/HEAD），
# 保证 raw 里任何判定都能绑定到代码版本，也不会把多段汇总表误读成多份结果。
Begin-Run
Invoke-Preflight

if ($SelfTest) {
  # 自检通道：只注入合成判定行，**不跑任何 stage**。用于证明退出码语义（不依赖任何真实 stage 的可用性）。
  $items = @($SelfTest -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
  foreach ($it in $items) {
    switch ($it) {
      'pass'    { [void]$script:Summary.Add('selftest-pass|PASS|—|0') }
      'fail'    { [void]$script:Summary.Add('selftest-fail|FAIL|—|1') }
      'skip'    { [void]$script:Summary.Add('selftest-skip|SKIP|—|—') }
      'info'    { [void]$script:Summary.Add('selftest-info|INFO|—|—') }
      # 历史值：12-03 那轮 gates.sh 产出的就是它，旧退出逻辑把它算成"非失败"
      'blocked' { [void]$script:Summary.Add('selftest-blocked|BLOCKED|—|—') }
      # 一致性自检的负对照（2026-12-07 14:5x）：故意注入「PASS 却带 rc=1」的坏行，
      # 用来证明 GATE-SELFCHECK-FAIL 真的会触发、并强制降级为 INCONCLUSIVE(rc=3)。
      # 这是**唯一**可以制造违例的入口，只走 -SelfTest，不碰任何真实 stage。
      'rcmismatch' { [void]$script:Summary.Add('selftest-rcmismatch|PASS|—|1') }
      default   { [void]$script:Summary.Add("selftest-$it|$it|—|—") }
    }
  }
  Add-Raw @(
    ''
    '## 自检：合成判定（`-SelfTest`，不执行任何 stage）'
    ''
    "- 注入判定：$($items -join ', ')"
    '- 目的：证明**任何不在已知集合（PASS/FAIL/SKIP/INCONCLUSIVE/INFO）内的判定值，一律并入未定桶 => 整体 INCONCLUSIVE（rc=3）**。'
    '- 历史背景：`BLOCKED` 是 2026-12-03 那轮 `tools/gates.sh` 产出的判定值，旧退出逻辑只匹配 `*|FAIL|*`，于是 5 个 BLOCKED 仍 rc=0。'
    ''
  )
}
else {
switch ($Stage) {
  'preflight' { }   # preflight 已在上面执行
  'deps'    { Invoke-Deps }
  'fmt'     { Invoke-Fmt }
  'check'   { Invoke-Check }
  'layers'  { Invoke-Layers }
  'test'    { Invoke-Test }
  'compare' { Invoke-Compare }
  'gui'     { Invoke-Gui }
  'asserts' { Invoke-Asserts }
  # all 里也执行 asserts：未传 -Exe 时它会判 FAIL（按 Leader 口径，不回落到默认 exe）
  'all'     { Invoke-Deps; Invoke-Fmt; Invoke-Check; Invoke-Layers; Invoke-Test; Invoke-Compare; Invoke-Gui; Invoke-Asserts }
}
}  # end: if ($SelfTest) ... else { switch }

$summaryRc = Write-Summary
Write-Host ''
Write-Host "原始输出已追加到：$RawOut"
Write-Host '请把该文件**全文回传**给团队。'

# 退出码：0=PASS，1=FAIL，3=INCONCLUSIVE（有 SKIP）。
# **禁止把 SKIP 当通过**：环境残缺时门禁必须明确说"没查成"，而不是安静地退出 0。
if ($summaryRc -ne 0) { exit $summaryRc } else { exit 0 }

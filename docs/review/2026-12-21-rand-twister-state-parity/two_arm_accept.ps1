<#
    TL-L2-RAND-TWISTER-PARITY 两臂验收（Windows / PowerShell 5.1+ / pwsh 7+）

    目的：在**同一份参考数据**上证明两件事——
      * A 臂（默认）没有改变行为：A 臂 = `git worktree` 出的 HEAD 树（纯净基线），默认走 LCG，
        其 `rand` 首值必须与改造前逐位相同；
      * B 臂（opt-in）真的对上了 MATLAB：B 臂 = 当前工作树 + `RUNMAT_RNG_ENGINE=twister`，
        `rng` 状态必须 625x1、`rand` 首值必须与 MATLAB R2026a 参考位型相同。

    两臂互不干扰：A 臂在独立 worktree（默认 %TEMP%），B 臂在当前树；每臂单独 cargo build、
    单独跑 probe，逐项比较后打印逐项 diff，最后清理 worktree（-KeepWorktree 可保留现场）。

    用法：
      pwsh docs/review/2026-12-21-rand-twister-state-parity/two_arm_accept.ps1
      pwsh ... -SkipBuild          # 已构建过，只跑检查
      pwsh ... -KeepWorktree       # 保留 A 臂 worktree 供人工排查
    退出码：0 = 全部 PASS；1 = 有 FAIL；2 = 环境/构建失败（INCONCLUSIVE，不是通过）。
#>
[CmdletBinding()]
param(
    [string]$RepoRoot = "",
    [string]$WorktreeDir = "",
    [string]$PatchFile = "",
    [switch]$SkipBuild,
    [switch]$KeepWorktree
)

$ErrorActionPreference = "Stop"

# ---------------------------------------------------------------- 期望值表
# A 臂（HEAD 的 64-bit LCG）`rng(seed); rand` 首值。
# 来源：MT19937-PATCH-PLAN.md §1 表（源码转写）；其中 seed=42 另有 docs/gaps.md K57 真二进制实测锚。
$ExpectedA = [ordered]@{
    "seed0.a1"        = 0.097251095525163644
    "seed1.a1"        = 0.522676371628915
    "seed42.a1"       = 0.6800231656097514
    "seed20261211.a1" = 0.038170047365107429
    "default.a1"      = 0.097251095525163644
}
$ExpectedAShape = "1x2"

# B 臂（MATLAB R2026a rng(s,'twister'); rand）首值，取自 tests/fixtures/rand_r2026a/ 同源数据。
$ExpectedB = [ordered]@{
    "seed0.a1"        = 0.81472368639317894
    "seed1.a1"        = 0.417022004702574
    "seed42.a1"       = 0.37454011884736249
    "seed20261211.a1" = 0.57348462456004323
    "default.a1"      = 0.81472368639317894
}
$ExpectedBShape = "625x1"

# ---------------------------------------------------------------- 路径
if (-not $RepoRoot) {
    $RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..\..")).Path
}
if (-not $PatchFile) {
    $PatchFile = Join-Path $PSScriptRoot "mt19937-engine.patch"
}
if (-not $WorktreeDir) {
    $WorktreeDir = Join-Path $env:TEMP ("tl-rand-arm-a-" + [guid]::NewGuid().ToString("N").Substring(0, 8))
}
$Marker = "TL-RAND-TWISTER-ARM"

$script:Failures = New-Object System.Collections.Generic.List[string]
$script:EnvBroken = $false

function Write-Section([string]$text) {
    Write-Host ""
    Write-Host ("=== " + $text) -ForegroundColor Cyan
}

function Add-Fail([string]$text) {
    Write-Host ("  FAIL " + $text) -ForegroundColor Red
    $script:Failures.Add($text) | Out-Null
}

function Add-Pass([string]$text) {
    Write-Host ("  PASS " + $text) -ForegroundColor Green
}

function Invoke-Checked([string]$exe, [string[]]$arguments, [string]$workDir) {
    Push-Location $workDir
    try {
        $lines = & $exe @arguments 2>&1
        foreach ($line in $lines) { Write-Host $line }
        $script:LastOutput = $lines
        return $LASTEXITCODE
    }
    finally {
        Pop-Location
    }
}

# 从最近一次 cargo test 输出里累计 "test result: ok. N passed" 的 N。
# 用于识破「过滤器一个测试都没匹配 ⇒ 0 passed 也算退出码 0」的假绿。
function Get-TestsPassed {
    $total = 0
    foreach ($line in $script:LastOutput) {
        if ($line -match "test result: ok\. (\d+) passed") {
            $total += [int]$Matches[1]
        }
    }
    return $total
}

function Get-DoubleBits([string]$text) {
    $value = [double]::Parse($text, [System.Globalization.CultureInfo]::InvariantCulture)
    return [BitConverter]::DoubleToInt64Bits($value)
}

# 把 probe 的 stdout 解析成 key=value（key 形如 state_shape / seed0.a1）
function ConvertFrom-ProbeOutput([string[]]$lines) {
    $map = @{}
    foreach ($line in $lines) {
        $trimmed = $line.Trim()
        $eq = $trimmed.IndexOf("=")
        if ($eq -lt 1) { continue }
        $key = $trimmed.Substring(0, $eq).Trim()
        $value = $trimmed.Substring($eq + 1).Trim()
        if ($key -match "^[A-Za-z_][A-Za-z0-9_.]*$") {
            $map[$key] = $value
        }
    }
    return $map
}

function Compare-ArmValues([string]$armName, $actual, [System.Collections.Specialized.OrderedDictionary]$expected, [string]$expectedShape) {
    $ok = $true
    $shape = $actual["state_shape"]
    if ($shape -ne $expectedShape) {
        Add-Fail ("[{0}] rng 状态形状 {1} != 期望 {2}" -f $armName, $shape, $expectedShape)
        $ok = $false
    }
    else {
        Add-Pass ("[{0}] rng 状态形状 {1}" -f $armName, $shape)
    }
    foreach ($key in $expected.Keys) {
        if (-not $actual.ContainsKey($key)) {
            Add-Fail ("[{0}] probe 缺少 {1}" -f $armName, $key)
            $ok = $false
            continue
        }
        $expectedBits = Get-DoubleBits ($expected[$key].ToString("R", [System.Globalization.CultureInfo]::InvariantCulture))
        $actualBits = Get-DoubleBits $actual[$key]
        if ($actualBits -ne $expectedBits) {
            Add-Fail ("[{0}] {1}: 实测 {2} ({3}) != 期望 {4} ({5})" -f `
                    $armName, $key, $actual[$key], ("{0:X16}" -f $actualBits), $expected[$key], ("{0:X16}" -f $expectedBits))
            $ok = $false
        }
        else {
            Add-Pass ("[{0}] {1} = {2} ({3})" -f $armName, $key, $actual[$key], ("{0:X16}" -f $actualBits))
        }
    }
    return $ok
}

# ---------------------------------------------------------------- 前置检查
Write-Section "0. 环境"
Write-Host ("repo      = " + $RepoRoot)
Write-Host ("worktree  = " + $WorktreeDir)
Write-Host ("patch     = " + $PatchFile)

if (-not (Test-Path (Join-Path $RepoRoot "Cargo.toml"))) {
    Write-Host "找不到 Cargo.toml，RepoRoot 不对" -ForegroundColor Red
    exit 2
}
if (-not (Get-Command git -ErrorAction SilentlyContinue) -or -not (Get-Command cargo -ErrorAction SilentlyContinue)) {
    Write-Host "缺少 git 或 cargo，无法执行两臂验收（INCONCLUSIVE）" -ForegroundColor Red
    exit 2
}
if (-not (Test-Path $PatchFile)) {
    Write-Host ("缺少覆盖包 " + $PatchFile + "（INCONCLUSIVE）") -ForegroundColor Red
    exit 2
}

# ---------------------------------------------------------------- A 臂工作树
Write-Section "1. 准备 A 臂（HEAD worktree，纯净基线）"
if (Test-Path $WorktreeDir) {
    Write-Host "worktree 目录已存在，先移除：" + $WorktreeDir
    & git -C $RepoRoot worktree remove --force $WorktreeDir 2>&1 | Out-Null
    if (Test-Path $WorktreeDir) {
        Remove-Item -Recurse -Force $WorktreeDir
    }
}
& git -C $RepoRoot worktree add --detach $WorktreeDir HEAD
if ($LASTEXITCODE -ne 0) {
    Write-Host "git worktree add 失败（INCONCLUSIVE）" -ForegroundColor Red
    exit 2
}

$dirty = & git -C $WorktreeDir status --porcelain
if ($dirty) {
    Add-Fail ("A 臂 worktree 不是纯净 HEAD：" + ($dirty -join "; "))
}
else {
    Add-Pass "A 臂 worktree = HEAD（工作区干净）"
}

# 覆盖包必须能干净地打到 HEAD 基线（证明 diff 与基线匹配）
& git -C $WorktreeDir apply --check $PatchFile
if ($LASTEXITCODE -ne 0) {
    Add-Fail "覆盖包无法应用到 HEAD 基线（git apply --check 失败）"
}
else {
    Add-Pass "覆盖包可干净应用到 HEAD 基线"
}

# ---------------------------------------------------------------- 构建
$armA = $WorktreeDir
$armB = $RepoRoot
$binA = Join-Path $armA "target\debug\tensorlab.exe"
$binB = Join-Path $armB "target\debug\tensorlab.exe"

if (-not $SkipBuild) {
    Write-Section "2. 构建两臂（cargo build -p tl-cli，各自 target）"
    $rc = Invoke-Checked "cargo" @("build", "-p", "tl-cli") $armA
    if ($rc -ne 0) {
        Write-Host "A 臂构建失败，后续检查无法进行（INCONCLUSIVE）" -ForegroundColor Red
        exit 2
    }
    Add-Pass "A 臂构建完成"
    $rc = Invoke-Checked "cargo" @("build", "-p", "tl-cli") $armB
    if ($rc -ne 0) {
        Write-Host "B 臂构建失败，后续检查无法进行（INCONCLUSIVE）" -ForegroundColor Red
        exit 2
    }
    Add-Pass "B 臂构建完成"
}

if (-not (Test-Path $binA)) { Add-Fail ("A 臂二进制缺失：" + $binA) ; $script:EnvBroken = $true }
if (-not (Test-Path $binB)) { Add-Fail ("B 臂二进制缺失：" + $binB) ; $script:EnvBroken = $true }
if ($script:EnvBroken) {
    Write-Host "二进制缺失，probe 无法执行（INCONCLUSIVE）" -ForegroundColor Red
    exit 2
}

# ---------------------------------------------------------------- probe
Write-Section "3. 生成 probe 脚本与 C1（离线纯算法单测，两臂都应绿）"

$probe = Join-Path $env:TEMP ("tl_rand_probe_" + [guid]::NewGuid().ToString("N").Substring(0, 8) + ".m")
$probeLines = @(
    "s = rng(0);",
    "sz = size(s.State);",
    "fprintf('state_shape=%dx%d\n', sz(1), sz(2));",
    "fprintf('seed0.a1=%.17g\n', rand);",
    "rng(1); fprintf('seed1.a1=%.17g\n', rand);",
    "rng(42); fprintf('seed42.a1=%.17g\n', rand);",
    "rng(20261211); fprintf('seed20261211.a1=%.17g\n', rand);",
    "rng('default'); fprintf('default.a1=%.17g\n', rand);",
    "fprintf('" + $Marker + "\n');"
)
Set-Content -Path $probe -Value $probeLines -Encoding ASCII
Write-Host ("probe = " + $probe)

# C1-A：HEAD 树的参考数据自洽性（该测试在 HEAD 即存在；0 个测试被匹配视为失败，防假绿）
$rc = Invoke-Checked "cargo" @("test", "-p", "runmat-runtime", "--lib", "rand_reference_files_decode_to_mt19937_state", "--", "--nocapture") $armA
$passed = Get-TestsPassed
if ($rc -ne 0 -or $passed -lt 1) {
    Add-Fail ("C1-A HEAD 参考数据自洽性未通过（rc={0}, passed={1}）" -f $rc, $passed)
}
else {
    Add-Pass ("C1-A HEAD 参考数据自洽性（{0} passed）" -f $passed)
}

# C1-B：当前树的离线引擎对照（不读 env、不碰全局 RNG）
$rc = Invoke-Checked "cargo" @("test", "-p", "runmat-runtime", "--lib", "mt19937_engine_matches_matlab_reference_state", "--", "--nocapture") $armB
$passed = Get-TestsPassed
if ($rc -ne 0 -or $passed -lt 1) {
    Add-Fail ("C1-B 离线引擎 4x624 对照未通过（rc={0}, passed={1}）" -f $rc, $passed)
}
else {
    Add-Pass ("C1-B 离线引擎 4x624 对照（{0} passed）" -f $passed)
}

$rc = Invoke-Checked "cargo" @("test", "-p", "runmat-runtime", "--lib", "skip_uniforms_matches_sequential_draws_for_both_engines") $armB
$passed = Get-TestsPassed
if ($rc -ne 0 -or $passed -lt 1) {
    Add-Fail ("C1-B skip_uniforms 等价性未通过（rc={0}, passed={1}）" -f $rc, $passed)
}
else {
    Add-Pass ("C1-B skip_uniforms 等价性（{0} passed）" -f $passed)
}

# ---------------------------------------------------------------- C2 A 臂默认流
Write-Section "4. C2：A 臂（HEAD，默认 LCG）默认流逐位不变"
$outA = & $binA run $probe 2>&1
Write-Host ($outA -join "`n")
if (-not ($outA -contains $Marker)) {
    Add-Fail "A 臂 probe 未跑到结尾（缺少结束标记），输出来自中途失败"
}
$mapA = ConvertFrom-ProbeOutput $outA
$null = Compare-ArmValues "A" $mapA $ExpectedA $ExpectedAShape

# 附：A 臂既有随机单测（断言未改，绿 ⇒ 默认流未变；至少要有 10 个测试被匹配）
$rc = Invoke-Checked "cargo" @("test", "-p", "runmat-runtime", "--lib", "stats::random", "--", "--test-threads=1") $armA
$passed = Get-TestsPassed
if ($rc -ne 0 -or $passed -lt 10) {
    Add-Fail ("C2-A 既有 stats::random 单测在 A 臂未全绿（rc={0}, passed={1}）" -f $rc, $passed)
}
else {
    Add-Pass ("C2-A 既有 stats::random 单测全绿（{0} passed）" -f $passed)
}

# ---------------------------------------------------------------- C3 B 臂宿主对照
Write-Section "5. C3：B 臂（RUNMAT_RNG_ENGINE=twister）宿主 4 seed 与 MATLAB 4x624 逐字一致"
$env:RUNMAT_RNG_ENGINE = "twister"
try {
    $rc = Invoke-Checked "cargo" @("test", "-p", "runmat-runtime", "--lib", "rand_host_stream_matches_matlab_r2026a_twister", "--", "--ignored", "--nocapture") $armB
    $passed = Get-TestsPassed
    if ($rc -ne 0 -or $passed -lt 1) {
        Add-Fail ("C3 宿主 625 字状态对照未通过（rc={0}, passed={1}；见上方逐 seed 报告）" -f $rc, $passed)
    }
    else {
        Add-Pass ("C3 宿主 625 字状态对照 4/4 seed（{0} passed）" -f $passed)
    }

    # ------------------------------------------------------------ C4 B 臂布局与首值
    Write-Section "6. C4：B 臂 rng 状态 625x1 + rand 首值与 MATLAB 一致 + 与 A 臂不同流"
    $outB = & $binB run $probe 2>&1
    Write-Host ($outB -join "`n")
    if (-not ($outB -contains $Marker)) {
        Add-Fail "B 臂 probe 未跑到结尾（缺少结束标记），输出来自中途失败"
    }
    $mapB = ConvertFrom-ProbeOutput $outB
    $null = Compare-ArmValues "B" $mapB $ExpectedB $ExpectedBShape

    $beforeDiff = $script:Failures.Count
    foreach ($key in $ExpectedB.Keys) {
        if ($mapA.ContainsKey($key) -and $mapB.ContainsKey($key)) {
            if ((Get-DoubleBits $mapA[$key]) -eq (Get-DoubleBits $mapB[$key])) {
                Add-Fail ("C4 {0} 在两臂相同（{1}），开关没有生效" -f $key, $mapA[$key])
            }
        }
    }
    if ($script:Failures.Count -eq $beforeDiff) {
        Add-Pass "C4 两臂值互不相同（开关生效）"
    }
}
finally {
    Remove-Item Env:\RUNMAT_RNG_ENGINE -ErrorAction SilentlyContinue
}

# ---------------------------------------------------------------- 清理
Write-Section "7. 清理"
if ($KeepWorktree) {
    Write-Host ("保留 A 臂 worktree：" + $WorktreeDir)
}
else {
    & git -C $RepoRoot worktree remove --force $WorktreeDir | Out-Null
    Write-Host "已移除 A 臂 worktree"
}
Remove-Item $probe -ErrorAction SilentlyContinue

# ---------------------------------------------------------------- 汇总
Write-Section "结果"
if ($script:Failures.Count -eq 0) {
    Write-Host "ALL PASS（C1-C4）" -ForegroundColor Green
    exit 0
}
Write-Host ("失败 " + $script:Failures.Count + " 项：") -ForegroundColor Red
foreach ($failure in $script:Failures) {
    Write-Host ("  - " + $failure) -ForegroundColor Red
}
exit 1

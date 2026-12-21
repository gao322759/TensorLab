<#
    TL-L2-RAND-TWISTER-PARITY two-arm acceptance test.

    Target: Windows PowerShell 5.1 and PowerShell 7+. Pure ASCII, CRLF, no BOM,
    no PS7-only syntax, so 5.1 loads it without code page problems.

    What the two arms are (simple on purpose):
      * Arm A = `git worktree` of the baseline ref (default HEAD). It must be the
        PRE-CHANGE code, so the script only asserts that its source does NOT
        contain the MT19937 engine. It never patches or reverts anything.
      * Arm B = the user's current working tree. The user applies the engine-only
        patch BEFORE running this script; the script only asserts that the engine
        is present, then builds and probes it.

    Precondition for arm B (apply once, from the repo root):
      git apply docs/review/2026-12-21-rand-twister-state-parity/mt19937-engine.patch

    Optional canary tests (needed for checks C1 and C3):
      git apply docs/review/2026-12-21-rand-twister-state-parity/mt19937-canary-tests.patch

    Checks:
      C1  offline pure-algorithm tests on arm B (skipped when the canary patch
          is not applied)
      C2  default stream unchanged: arm A probe, arm B probe with the env var
          cleared, plus the existing stats::random unit tests on arm B
      C3  arm B host 4x624 state vs MATLAB reference (skipped without canary)
      C4  arm B rng state 625x1, first rand values vs MATLAB, and values differ
          from arm A

    Usage:
      powershell -NoProfile -ExecutionPolicy Bypass -File two_arm_accept.ps1
      powershell ... -SkipBuild          # already built, run checks only
      powershell ... -KeepWorktree       # keep the arm A worktree
      powershell ... -BaselineRef 466f6be

    Exit codes: 0 = all executed checks PASS; 1 = at least one FAIL;
    2 = environment/build problem or missing precondition (INCONCLUSIVE).
#>
[CmdletBinding()]
param(
    [string]$RepoRoot = "",
    [string]$WorktreeDir = "",
    [string]$PatchFile = "",
    [string]$CanaryPatchFile = "",
    [string]$BaselineRef = "HEAD",
    [switch]$SkipBuild,
    [switch]$KeepWorktree
)

# Native commands write progress to stderr; never let that become a terminating
# error. Every command is judged by $LASTEXITCODE instead.
$ErrorActionPreference = "Continue"

# ---------------------------------------------------------------- expectations
# Arm A (pre-change 64-bit LCG): first value of `rng(seed); rand`.
# Source: MT19937-PATCH-PLAN.md section 1; seed=42 also has a real-binary anchor
# in docs/gaps.md K57.
$ExpectedA = [ordered]@{
    "seed0.a1"        = 0.097251095525163644
    "seed1.a1"        = 0.522676371628915
    "seed42.a1"       = 0.6800231656097514
    "seed20261211.a1" = 0.038170047365107429
    "default.a1"      = 0.097251095525163644
}
$ExpectedAShape = "1x2"

# Arm B (MATLAB R2026a rng(s,'twister'); rand): first values from
# tests/fixtures/rand_r2026a/.
$ExpectedB = [ordered]@{
    "seed0.a1"        = 0.81472368639317894
    "seed1.a1"        = 0.417022004702574
    "seed42.a1"       = 0.37454011884736249
    "seed20261211.a1" = 0.57348462456004323
    "default.a1"      = 0.81472368639317894
}
$ExpectedBShape = "625x1"

# ---------------------------------------------------------------- paths
if (-not $RepoRoot) {
    $RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..\..")).Path
}
if (-not $PatchFile) {
    $PatchFile = Join-Path $PSScriptRoot "mt19937-engine.patch"
}
if (-not $CanaryPatchFile) {
    $CanaryPatchFile = Join-Path $PSScriptRoot "mt19937-canary-tests.patch"
}
if (-not $WorktreeDir) {
    $suffix = [guid]::NewGuid().ToString("N").Substring(0, 8)
    $WorktreeDir = Join-Path $env:TEMP ("tl-rand-arm-a-" + $suffix)
}
$Marker = "TL-RAND-TWISTER-ARM"
$randomRel = "third_party/runmat/runmat-runtime/src/builtins/common/random.rs"
$rngRel = "third_party/runmat/runmat-runtime/src/builtins/stats/random/rng.rs"

$script:Failures = New-Object System.Collections.Generic.List[string]
$script:LastOutput = @()
$script:Skipped = New-Object System.Collections.Generic.List[string]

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

function Add-Skip([string]$text) {
    Write-Host ("  SKIP " + $text) -ForegroundColor Yellow
    $script:Skipped.Add($text) | Out-Null
}

# Run a native command, streaming both streams as plain text (5.1 turns bare
# stderr redirection into NativeCommandError), and return $LASTEXITCODE.
function Invoke-Checked([string]$exe, [string[]]$arguments, [string]$workDir) {
    Push-Location $workDir
    try {
        $lines = & $exe @arguments 2>&1 | ForEach-Object { "$_" }
        foreach ($line in $lines) {
            Write-Host $line
        }
        $script:LastOutput = @($lines)
        return $LASTEXITCODE
    }
    finally {
        Pop-Location
    }
}

# Sum of "test result: ok. N passed" over the last cargo test output. Protects
# against a filter that matches zero tests (exit code 0, nothing tested).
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

function Format-Bits([long]$bits) {
    return ("{0:X16}" -f $bits)
}

function ConvertFrom-ProbeOutput([string[]]$lines) {
    $map = @{}
    foreach ($line in $lines) {
        $trimmed = $line.Trim()
        $eq = $trimmed.IndexOf("=")
        if ($eq -lt 1) {
            continue
        }
        $key = $trimmed.Substring(0, $eq).Trim()
        $value = $trimmed.Substring($eq + 1).Trim()
        if ($key -match "^[A-Za-z_][A-Za-z0-9_.]*$") {
            $map[$key] = $value
        }
    }
    return $map
}

function Compare-ArmValues([string]$armName, $actual, $expected, [string]$expectedShape) {
    $ok = $true
    $shape = $actual["state_shape"]
    if ($shape -ne $expectedShape) {
        Add-Fail ("[" + $armName + "] rng state shape " + $shape + " != expected " + $expectedShape)
        $ok = $false
    }
    else {
        Add-Pass ("[" + $armName + "] rng state shape " + $shape)
    }
    foreach ($key in $expected.Keys) {
        if (-not $actual.ContainsKey($key)) {
            Add-Fail ("[" + $armName + "] probe output lacks " + $key)
            $ok = $false
            continue
        }
        $expectedText = $expected[$key].ToString("R", [System.Globalization.CultureInfo]::InvariantCulture)
        $expectedBits = Get-DoubleBits $expectedText
        $actualBits = Get-DoubleBits $actual[$key]
        if ($actualBits -ne $expectedBits) {
            Add-Fail ("[" + $armName + "] " + $key + ": got " + $actual[$key] + " (" + (Format-Bits $actualBits) + ") expected " + $expectedText + " (" + (Format-Bits $expectedBits) + ")")
            $ok = $false
        }
        else {
            Add-Pass ("[" + $armName + "] " + $key + " = " + $actual[$key] + " (" + (Format-Bits $actualBits) + ")")
        }
    }
    return $ok
}

function Clear-RngEngineEnv {
    Remove-Item Env:\RUNMAT_RNG_ENGINE -ErrorAction SilentlyContinue
}

# ---------------------------------------------------------------- preflight
Write-Section "0. Environment"
Write-Host ("repo        = " + $RepoRoot)
Write-Host ("worktree    = " + $WorktreeDir)
Write-Host ("patch       = " + $PatchFile)
Write-Host ("canary      = " + $CanaryPatchFile)
Write-Host ("baselineref = " + $BaselineRef)
Write-Host ("psversion   = " + $PSVersionTable.PSVersion.ToString())

if (-not (Test-Path (Join-Path $RepoRoot "Cargo.toml"))) {
    Write-Host "Cargo.toml not found, RepoRoot looks wrong" -ForegroundColor Red
    exit 2
}
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Write-Host "git not found, cannot run two-arm acceptance (INCONCLUSIVE)" -ForegroundColor Red
    exit 2
}
if (-not (Get-Command cargo -ErrorAction SilentlyContinue)) {
    Write-Host "cargo not found, cannot run two-arm acceptance (INCONCLUSIVE)" -ForegroundColor Red
    exit 2
}
if (-not (Test-Path $PatchFile)) {
    Write-Host ("engine patch missing: " + $PatchFile + " (INCONCLUSIVE)") -ForegroundColor Red
    exit 2
}

# Arm B precondition: the engine must already be applied to the current tree.
$armBRandom = Join-Path $RepoRoot $randomRel
$armBRng = Join-Path $RepoRoot $rngRel
$bHasEngine = $false
if (Test-Path $armBRandom) {
    $bHasEngine = [bool](Select-String -Path $armBRandom -Pattern "Mt19937" -SimpleMatch -Quiet)
}
if (-not $bHasEngine) {
    Write-Host ""
    Write-Host "Arm B precondition failed: the current tree has no MT19937 engine." -ForegroundColor Red
    Write-Host "Apply the engine-only patch first, from the repo root:" -ForegroundColor Red
    Write-Host ("  git apply """ + $PatchFile + """") -ForegroundColor Red
    Write-Host "Then re-run this script (INCONCLUSIVE for now)." -ForegroundColor Red
    exit 2
}
Add-Pass "arm B source contains MT19937 (engine patch applied)"

$bHasCanary = $false
if (Test-Path $armBRng) {
    $bHasCanary = [bool](Select-String -Path $armBRng -Pattern "mt19937_engine_matches_matlab_reference_state" -SimpleMatch -Quiet)
}
if ($bHasCanary) {
    Add-Pass "arm B source contains the canary tests (C1 and C3 will run)"
}
else {
    Add-Skip "canary tests not applied (C1 and C3 will be skipped)"
}

# ---------------------------------------------------------------- arm A
Write-Section "1. Prepare arm A (baseline worktree, no patching inside the script)"
if (Test-Path $WorktreeDir) {
    Write-Host ("worktree dir exists, removing: " + $WorktreeDir)
    & git -C $RepoRoot worktree remove --force $WorktreeDir 2>&1 | Out-Null
    if (Test-Path $WorktreeDir) {
        Remove-Item -Recurse -Force $WorktreeDir
    }
}
& git -C $RepoRoot worktree add --detach $WorktreeDir $BaselineRef 2>&1 | ForEach-Object { "$_" } | Out-Null
if ($LASTEXITCODE -ne 0) {
    Write-Host ("git worktree add failed for ref " + $BaselineRef + " (INCONCLUSIVE)") -ForegroundColor Red
    exit 2
}

$dirty = @(& git -C $WorktreeDir status --porcelain 2>&1 | ForEach-Object { "$_" })
if ($dirty.Count -gt 0) {
    Add-Fail ("arm A worktree is not clean: " + ($dirty -join "; "))
}
else {
    Add-Pass ("arm A worktree = " + $BaselineRef + " (clean)")
}

$armARandom = Join-Path $WorktreeDir $randomRel
$aHasEngine = $true
if (Test-Path $armARandom) {
    $aHasEngine = [bool](Select-String -Path $armARandom -Pattern "Mt19937" -SimpleMatch -Quiet)
}
else {
    Add-Fail ("arm A source file missing: " + $armARandom)
}
if ($aHasEngine) {
    Add-Fail "arm A source contains MT19937, it is not a pre-change baseline"
}
else {
    Add-Pass "arm A source has no MT19937 (pre-change LCG engine)"
}

# ---------------------------------------------------------------- build
$armA = $WorktreeDir
$armB = $RepoRoot
$binA = Join-Path $armA "target\debug\tensorlab.exe"
$binB = Join-Path $armB "target\debug\tensorlab.exe"

if (-not $SkipBuild) {
    Write-Section "2. Build both arms (cargo build -p tl-cli, separate targets)"
    $rc = Invoke-Checked "cargo" @("build", "-p", "tl-cli") $armA
    if ($rc -ne 0) {
        Write-Host "arm A build failed, later checks cannot run (INCONCLUSIVE)" -ForegroundColor Red
        exit 2
    }
    Add-Pass "arm A build finished"
    $rc = Invoke-Checked "cargo" @("build", "-p", "tl-cli") $armB
    if ($rc -ne 0) {
        Write-Host "arm B build failed, later checks cannot run (INCONCLUSIVE)" -ForegroundColor Red
        exit 2
    }
    Add-Pass "arm B build finished"
}

$binariesMissing = $false
if (-not (Test-Path $binA)) {
    Add-Fail ("arm A binary missing: " + $binA)
    $binariesMissing = $true
}
if (-not (Test-Path $binB)) {
    Add-Fail ("arm B binary missing: " + $binB)
    $binariesMissing = $true
}
if ($binariesMissing) {
    Write-Host "binaries missing, probe cannot run (INCONCLUSIVE)" -ForegroundColor Red
    exit 2
}

# ---------------------------------------------------------------- probe
Write-Section "3. Probe script"

$probe = Join-Path $env:TEMP ("tl_rand_probe_" + [guid]::NewGuid().ToString("N").Substring(0, 8) + ".m")
$probeLines = @(
    's = rng(0);',
    'sz = size(s.State);',
    "fprintf('state_shape=%dx%d\n', sz(1), sz(2));",
    "fprintf('seed0.a1=%.17g\n', rand);",
    "rng(1); fprintf('seed1.a1=%.17g\n', rand);",
    "rng(42); fprintf('seed42.a1=%.17g\n', rand);",
    "rng(20261211); fprintf('seed20261211.a1=%.17g\n', rand);",
    "rng('default'); fprintf('default.a1=%.17g\n', rand);",
    "fprintf('$Marker\n');"
)
Set-Content -Path $probe -Value $probeLines -Encoding ASCII
Write-Host ("probe = " + $probe)

function Invoke-Probe([string]$binary, [string]$name) {
    $lines = @(& $binary run $probe 2>&1 | ForEach-Object { "$_" })
    $rc = $LASTEXITCODE
    Write-Host ("--- probe " + $name + " (exit " + $rc + ")")
    foreach ($line in $lines) {
        Write-Host $line
    }
    if ($rc -ne 0) {
        Add-Fail ("probe " + $name + " exited with " + $rc)
    }
    if (-not ($lines -contains $Marker)) {
        Add-Fail ("probe " + $name + " did not reach the end marker (early failure)")
    }
    return @($lines)
}

# ---------------------------------------------------------------- C1
Write-Section "4. C1: offline pure-algorithm tests on arm B"
if ($bHasCanary) {
    Clear-RngEngineEnv
    $rc = Invoke-Checked "cargo" @("test", "-p", "runmat-runtime", "--lib", "mt19937_engine_matches_matlab_reference_state", "--", "--nocapture") $armB
    $passed = Get-TestsPassed
    if ($rc -ne 0 -or $passed -lt 1) {
        Add-Fail ("C1 offline engine 4x624 comparison failed (rc=" + $rc + ", passed=" + $passed + ")")
    }
    else {
        Add-Pass ("C1 offline engine 4x624 comparison (" + $passed + " passed)")
    }
    $rc = Invoke-Checked "cargo" @("test", "-p", "runmat-runtime", "--lib", "skip_uniforms_matches_sequential_draws_for_both_engines") $armB
    $passed = Get-TestsPassed
    if ($rc -ne 0 -or $passed -lt 1) {
        Add-Fail ("C1 skip_uniforms equivalence failed (rc=" + $rc + ", passed=" + $passed + ")")
    }
    else {
        Add-Pass ("C1 skip_uniforms equivalence (" + $passed + " passed)")
    }
}
else {
    Add-Skip "C1 needs the canary patch (mt19937-canary-tests.patch)"
}

# ---------------------------------------------------------------- C2
Write-Section "5. C2: default stream unchanged (env var cleared)"
Clear-RngEngineEnv

$outA = Invoke-Probe $binA "arm A"
$mapA = ConvertFrom-ProbeOutput $outA
$null = Compare-ArmValues "A" $mapA $ExpectedA $ExpectedAShape

$outB0 = Invoke-Probe $binB "arm B default"
$mapB0 = ConvertFrom-ProbeOutput $outB0
$null = Compare-ArmValues "B-default" $mapB0 $ExpectedA $ExpectedAShape

$rc = Invoke-Checked "cargo" @("test", "-p", "runmat-runtime", "--lib", "stats::random", "--", "--test-threads=1") $armB
$passed = Get-TestsPassed
if ($rc -ne 0 -or $passed -lt 10) {
    Add-Fail ("C2 existing stats::random tests not green on arm B (rc=" + $rc + ", passed=" + $passed + ")")
}
else {
    Add-Pass ("C2 existing stats::random tests green (" + $passed + " passed)")
}

# ---------------------------------------------------------------- C3 + C4
Write-Section "6. C3: arm B host 4x624 state vs MATLAB (env var set)"
$env:RUNMAT_RNG_ENGINE = "twister"
try {
    if ($bHasCanary) {
        $rc = Invoke-Checked "cargo" @("test", "-p", "runmat-runtime", "--lib", "rand_host_stream_matches_matlab_r2026a_twister", "--", "--ignored", "--nocapture") $armB
        $passed = Get-TestsPassed
        if ($rc -ne 0 -or $passed -lt 1) {
            Add-Fail ("C3 host 625-word state comparison failed (rc=" + $rc + ", passed=" + $passed + "; see per-seed report above)")
        }
        else {
            Add-Pass ("C3 host 625-word state comparison, 4 of 4 seeds (" + $passed + " passed)")
        }
    }
    else {
        Add-Skip "C3 needs the canary patch (mt19937-canary-tests.patch)"
    }

    Write-Section "7. C4: arm B rng state 625x1 + rand first values vs MATLAB"
    $outB = Invoke-Probe $binB "arm B twister"
    $mapB = ConvertFrom-ProbeOutput $outB
    $null = Compare-ArmValues "B" $mapB $ExpectedB $ExpectedBShape

    $failuresBefore = $script:Failures.Count
    foreach ($key in $ExpectedB.Keys) {
        if ($mapA.ContainsKey($key) -and $mapB.ContainsKey($key)) {
            if ((Get-DoubleBits $mapA[$key]) -eq (Get-DoubleBits $mapB[$key])) {
                Add-Fail ("C4 " + $key + " is identical on both arms (" + $mapA[$key] + "), switch did not take effect")
            }
        }
    }
    if ($script:Failures.Count -eq $failuresBefore) {
        Add-Pass "C4 arm A and arm B values differ (switch effective)"
    }
}
finally {
    Clear-RngEngineEnv
}

# ---------------------------------------------------------------- cleanup
Write-Section "8. Cleanup"
if ($KeepWorktree) {
    Write-Host ("keeping arm A worktree: " + $WorktreeDir)
}
else {
    & git -C $RepoRoot worktree remove --force $WorktreeDir 2>&1 | Out-Null
    Write-Host "arm A worktree removed"
}
Remove-Item $probe -ErrorAction SilentlyContinue

# ---------------------------------------------------------------- summary
Write-Section "Result"
if ($script:Skipped.Count -gt 0) {
    Write-Host ("skipped checks: " + $script:Skipped.Count)
    foreach ($skip in $script:Skipped) {
        Write-Host ("  - " + $skip) -ForegroundColor Yellow
    }
}
if ($script:Failures.Count -eq 0) {
    Write-Host "ALL EXECUTED CHECKS PASS" -ForegroundColor Green
    exit 0
}
Write-Host ("failures: " + $script:Failures.Count) -ForegroundColor Red
foreach ($failure in $script:Failures) {
    Write-Host ("  - " + $failure) -ForegroundColor Red
}
exit 1

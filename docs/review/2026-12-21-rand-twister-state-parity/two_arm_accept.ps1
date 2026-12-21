<#
    TL-L2-RAND-TWISTER-PARITY two-arm acceptance test.

    Target: Windows PowerShell 5.1 and PowerShell 7+. The file is pure ASCII
    (no BOM, no non-ASCII bytes) and avoids PS7-only syntax, so 5.1 reads it
    without code page problems.

    Goal: on the same reference data, prove two things:
      * Arm A (default) did not change behaviour: arm A is a clean `git worktree`
        of HEAD, it keeps the LCG engine, and its first `rand` values must be
        bit-identical to the pre-change values.
      * Arm B (opt-in) really matches MATLAB: arm B is the current working tree
        with RUNMAT_RNG_ENGINE=twister; `rng` state must be 625x1 and the first
        `rand` values must match MATLAB R2026a bit for bit.

    The two arms do not interfere: arm A lives in its own worktree (default
    %TEMP%), arm B is the current tree. Each arm is built separately, probed
    separately, compared item by item with a diff printout, and the worktree is
    removed at the end (-KeepWorktree keeps it for inspection).

    Arm A construction (important): arm A must be the PRE-CHANGE code. Two
    situations are supported and detected automatically:
      * HEAD is still pristine (the engine patch was never committed):
        `git apply --check` succeeds and nothing is changed;
      * HEAD already contains the engine patch (committed): the patch is
        reverse-applied inside the throw-away worktree, so arm A becomes the
        pre-change tree again. The user's own tree is never modified.

    Usage:
      powershell -NoProfile -ExecutionPolicy Bypass -File two_arm_accept.ps1
      powershell ... -SkipBuild        # already built, run checks only
      powershell ... -KeepWorktree     # keep the arm A worktree

    Exit codes: 0 = all PASS; 1 = at least one FAIL; 2 = environment or build
    problem (INCONCLUSIVE, not a pass).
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

# ---------------------------------------------------------------- expectations
# Arm A (HEAD 64-bit LCG): first value of `rng(seed); rand`.
# Source: MT19937-PATCH-PLAN.md section 1 (source transcription); seed=42 also
# has a real-binary anchor in docs/gaps.md K57.
$ExpectedA = [ordered]@{
    "seed0.a1"        = 0.097251095525163644
    "seed1.a1"        = 0.522676371628915
    "seed42.a1"       = 0.6800231656097514
    "seed20261211.a1" = 0.038170047365107429
    "default.a1"      = 0.097251095525163644
}
$ExpectedAShape = "1x2"

# Arm B (MATLAB R2026a rng(s,'twister'); rand): first values from the same
# reference data set in tests/fixtures/rand_r2026a/.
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
if (-not $WorktreeDir) {
    $suffix = [guid]::NewGuid().ToString("N").Substring(0, 8)
    $WorktreeDir = Join-Path $env:TEMP ("tl-rand-arm-a-" + $suffix)
}
$Marker = "TL-RAND-TWISTER-ARM"

$script:Failures = New-Object System.Collections.Generic.List[string]
$script:LastOutput = @()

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
        foreach ($line in $lines) {
            Write-Host $line
        }
        $script:LastOutput = $lines
        return $LASTEXITCODE
    }
    finally {
        Pop-Location
    }
}

# Sum of "test result: ok. N passed" over the last cargo test output.
# Guards against a filter that matches zero tests (exit code 0, nothing tested).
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

# Parse probe output lines "key=value" (keys like state_shape / seed0.a1).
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

# ---------------------------------------------------------------- preflight
Write-Section "0. Environment"
Write-Host ("repo      = " + $RepoRoot)
Write-Host ("worktree  = " + $WorktreeDir)
Write-Host ("patch     = " + $PatchFile)
Write-Host ("psversion = " + $PSVersionTable.PSVersion.ToString())

if (-not (Test-Path (Join-Path $RepoRoot "Cargo.toml"))) {
    Write-Host "Cargo.toml not found, RepoRoot looks wrong" -ForegroundColor Red
    exit 2
}
$gitCmd = Get-Command git -ErrorAction SilentlyContinue
if (-not $gitCmd) {
    Write-Host "git not found, cannot run two-arm acceptance (INCONCLUSIVE)" -ForegroundColor Red
    exit 2
}
$cargoCmd = Get-Command cargo -ErrorAction SilentlyContinue
if (-not $cargoCmd) {
    Write-Host "cargo not found, cannot run two-arm acceptance (INCONCLUSIVE)" -ForegroundColor Red
    exit 2
}
if (-not (Test-Path $PatchFile)) {
    Write-Host ("patch bundle missing: " + $PatchFile + " (INCONCLUSIVE)") -ForegroundColor Red
    exit 2
}

# ---------------------------------------------------------------- arm A worktree
Write-Section "1. Prepare arm A (pre-change code in a throw-away worktree)"
if (Test-Path $WorktreeDir) {
    Write-Host ("worktree dir exists, removing: " + $WorktreeDir)
    & git -C $RepoRoot worktree remove --force $WorktreeDir 2>&1 | Out-Null
    if (Test-Path $WorktreeDir) {
        Remove-Item -Recurse -Force $WorktreeDir
    }
}
& git -C $RepoRoot worktree add --detach $WorktreeDir HEAD | Out-Null
if ($LASTEXITCODE -ne 0) {
    Write-Host "git worktree add failed (INCONCLUSIVE)" -ForegroundColor Red
    exit 2
}

$dirty = @(& git -C $WorktreeDir status --porcelain)
if ($dirty.Count -gt 0) {
    Add-Fail ("arm A worktree is not clean HEAD: " + ($dirty -join "; "))
}
else {
    Add-Pass "arm A worktree starts from a clean HEAD"
}

# Arm A must be the pre-change code; detect whether HEAD already carries the patch.
$armMode = "unknown"
& git -C $WorktreeDir apply --check $PatchFile 2>&1 | Out-Null
if ($LASTEXITCODE -eq 0) {
    $armMode = "pristine"
    Add-Pass "HEAD is already the pre-change baseline (patch not applied yet)"
}
else {
    & git -C $WorktreeDir apply -R --check $PatchFile 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) {
        Add-Fail "patch bundle neither applies nor reverses against HEAD; arm A cannot be built"
    }
    else {
        & git -C $WorktreeDir apply -R $PatchFile 2>&1 | Out-Null
        if ($LASTEXITCODE -ne 0) {
            Add-Fail "reverse-apply of the patch failed inside the arm A worktree"
        }
        else {
            $armMode = "reverted"
            Add-Pass "arm A = HEAD with the engine patch reverted (pre-change code)"
        }
    }
}

$expectedChanged = 0
if ($armMode -eq "reverted") {
    $expectedChanged = 3
}
$status = @(& git -C $WorktreeDir status --porcelain)
$rsChanges = @($status | Where-Object { $_ -match "third_party/runmat/.+\.rs$" })
if ($status.Count -ne $expectedChanged -or $rsChanges.Count -ne $expectedChanged) {
    Add-Fail ("arm A worktree change set is unexpected: " + ($status -join "; "))
}
else {
    Add-Pass ("arm A worktree change set = " + $expectedChanged + " Rust file(s)")
}

$randomRel = "third_party/runmat/runmat-runtime/src/builtins/common/random.rs"
$armARandom = Join-Path $WorktreeDir $randomRel
$armBRandom = Join-Path $RepoRoot $randomRel

$aHasEngine = $true
if (Test-Path $armARandom) {
    $aHasEngine = [bool](Select-String -Path $armARandom -Pattern "Mt19937" -SimpleMatch -Quiet)
}
else {
    Add-Fail ("arm A source file missing: " + $armARandom)
}
$bHasEngine = $false
if (Test-Path $armBRandom) {
    $bHasEngine = [bool](Select-String -Path $armBRandom -Pattern "Mt19937" -SimpleMatch -Quiet)
}
else {
    Add-Fail ("arm B source file missing: " + $armBRandom)
}
if ($aHasEngine) {
    Add-Fail "arm A source still contains MT19937, baseline is not pre-change"
}
else {
    Add-Pass "arm A source has no MT19937 (pre-change LCG engine)"
}
if ($bHasEngine) {
    Add-Pass "arm B source contains MT19937 (patched engine)"
}
else {
    Add-Fail "arm B source lacks MT19937, patched tree expected"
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

# ---------------------------------------------------------------- probe + C1
Write-Section "3. Generate probe script and run C1 (offline pure-algorithm tests)"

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

# C1-A: reference-data self consistency, already present in HEAD.
$rc = Invoke-Checked "cargo" @("test", "-p", "runmat-runtime", "--lib", "rand_reference_files_decode_to_mt19937_state", "--", "--nocapture") $armA
$passed = Get-TestsPassed
if ($rc -ne 0 -or $passed -lt 1) {
    Add-Fail ("C1-A HEAD reference-data self check failed (rc=" + $rc + ", passed=" + $passed + ")")
}
else {
    Add-Pass ("C1-A HEAD reference-data self check (" + $passed + " passed)")
}

# C1-B: offline engine comparison on the current tree.
$rc = Invoke-Checked "cargo" @("test", "-p", "runmat-runtime", "--lib", "mt19937_engine_matches_matlab_reference_state", "--", "--nocapture") $armB
$passed = Get-TestsPassed
if ($rc -ne 0 -or $passed -lt 1) {
    Add-Fail ("C1-B offline engine 4x624 comparison failed (rc=" + $rc + ", passed=" + $passed + ")")
}
else {
    Add-Pass ("C1-B offline engine 4x624 comparison (" + $passed + " passed)")
}

$rc = Invoke-Checked "cargo" @("test", "-p", "runmat-runtime", "--lib", "skip_uniforms_matches_sequential_draws_for_both_engines") $armB
$passed = Get-TestsPassed
if ($rc -ne 0 -or $passed -lt 1) {
    Add-Fail ("C1-B skip_uniforms equivalence failed (rc=" + $rc + ", passed=" + $passed + ")")
}
else {
    Add-Pass ("C1-B skip_uniforms equivalence (" + $passed + " passed)")
}

# ---------------------------------------------------------------- C2 arm A
Write-Section "4. C2: arm A (HEAD, default LCG) default stream unchanged"
$outA = & $binA run $probe 2>&1
Write-Host ($outA -join "`n")
if (-not ($outA -contains $Marker)) {
    Add-Fail "arm A probe did not reach the end marker (output came from an early failure)"
}
$mapA = ConvertFrom-ProbeOutput $outA
$null = Compare-ArmValues "A" $mapA $ExpectedA $ExpectedAShape

# Existing random unit tests on arm A (assertions unchanged, green => stream unchanged).
$rc = Invoke-Checked "cargo" @("test", "-p", "runmat-runtime", "--lib", "stats::random", "--", "--test-threads=1") $armA
$passed = Get-TestsPassed
if ($rc -ne 0 -or $passed -lt 10) {
    Add-Fail ("C2-A existing stats::random tests not green on arm A (rc=" + $rc + ", passed=" + $passed + ")")
}
else {
    Add-Pass ("C2-A existing stats::random tests green (" + $passed + " passed)")
}

# ---------------------------------------------------------------- C3 arm B
Write-Section "5. C3: arm B (RUNMAT_RNG_ENGINE=twister) host 4-seed state vs MATLAB 4x624"
$env:RUNMAT_RNG_ENGINE = "twister"
try {
    $rc = Invoke-Checked "cargo" @("test", "-p", "runmat-runtime", "--lib", "rand_host_stream_matches_matlab_r2026a_twister", "--", "--ignored", "--nocapture") $armB
    $passed = Get-TestsPassed
    if ($rc -ne 0 -or $passed -lt 1) {
        Add-Fail ("C3 host 625-word state comparison failed (rc=" + $rc + ", passed=" + $passed + "; see per-seed report above)")
    }
    else {
        Add-Pass ("C3 host 625-word state comparison, 4 of 4 seeds (" + $passed + " passed)")
    }

    # ------------------------------------------------------------ C4 arm B
    Write-Section "6. C4: arm B rng state 625x1 + rand first values vs MATLAB + different stream"
    $outB = & $binB run $probe 2>&1
    Write-Host ($outB -join "`n")
    if (-not ($outB -contains $Marker)) {
        Add-Fail "arm B probe did not reach the end marker (output came from an early failure)"
    }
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
    Remove-Item Env:\RUNMAT_RNG_ENGINE -ErrorAction SilentlyContinue
}

# ---------------------------------------------------------------- cleanup
Write-Section "7. Cleanup"
if ($KeepWorktree) {
    Write-Host ("keeping arm A worktree: " + $WorktreeDir)
}
else {
    & git -C $RepoRoot worktree remove --force $WorktreeDir | Out-Null
    Write-Host "arm A worktree removed"
}
Remove-Item $probe -ErrorAction SilentlyContinue

# ---------------------------------------------------------------- summary
Write-Section "Result"
if ($script:Failures.Count -eq 0) {
    Write-Host "ALL PASS (C1-C4)" -ForegroundColor Green
    exit 0
}
Write-Host ("failures: " + $script:Failures.Count) -ForegroundColor Red
foreach ($failure in $script:Failures) {
    Write-Host ("  - " + $failure) -ForegroundColor Red
}
exit 1

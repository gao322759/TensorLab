<#
    TL-L2-RAND-TWISTER-PARITY two-arm acceptance test (reuse-binary mode).

    Target: Windows PowerShell 5.1 and PowerShell 7+. Pure ASCII, CRLF, no BOM,
    no PS7-only syntax. Native stderr is captured with Continue + "2>&1 |
    ForEach-Object", success is judged only by $LASTEXITCODE.

    Arms (no worktree, no apply/revert inside this script):
      * Arm A = a PRE-CHANGE frozen executable, by default
          target\artifacts\tensorlab-c7aa3a66-20261221-011534.exe
        (built from HEAD 466f6be). Override with -AArmExe. If it is missing the
        script stops with exit code 2. Arm A keeps the old LCG stream.
      * Arm B = the user's current tree with the engine-only patch applied. The
        script runs an INCREMENTAL `cargo build -p tl-cli` inside the existing
        `target` directory (so the already-built HDF5 is reused, nothing is
        rebuilt from scratch), then runs target\debug\tensorlab.exe with
        RUNMAT_RNG_ENGINE=twister.

    User steps (from the repo root, clean working tree):
      git apply docs/review/2026-12-21-rand-twister-state-parity/mt19937-engine.patch
      git apply docs/review/2026-12-21-rand-twister-state-parity/mt19937-canary-tests.patch   # optional
      powershell -NoProfile -ExecutionPolicy Bypass -File docs\review\2026-12-21-rand-twister-state-parity\two_arm_accept.ps1

    If the incremental build still re-runs the HDF5 step and CMake rejects the
    "Visual Studio 18 2026" generator, switch the generator to Ninja (CMake is
    already able to reuse the existing build tree) and rebuild incrementally:
      $env:CMAKE_GENERATOR = "Ninja"
      cargo build -p tl-cli
    Ninja must be on PATH (or pass CMAKE_MAKE_PROGRAM). Do NOT set
    CARGO_TARGET_DIR to a fresh directory: that is exactly what forces a full
    re-build and the CMake generator error.

    Checks:
      C1  offline pure-algorithm tests on arm B (skipped without canary patch)
      C2  default stream unchanged: arm A probe = LCG values, arm B probe with
          the env var cleared = the same LCG values, existing stats::random
          tests green on arm B
      C3  arm B host 4x624 state vs MATLAB (skipped without canary patch)
      C4  arm B with env var: rng state 625x1, first rand values match MATLAB,
          and differ from arm A

    Exit codes: 0 = all executed checks PASS; 1 = at least one FAIL;
    2 = missing precondition / build problem (INCONCLUSIVE).
#>
[CmdletBinding()]
param(
    [string]$RepoRoot = "",
    [string]$AArmExe = "",
    [string]$PatchFile = "",
    [string]$CanaryPatchFile = "",
    [switch]$SkipBuild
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
if (-not $AArmExe) {
    $AArmExe = Join-Path $RepoRoot "target\artifacts\tensorlab-c7aa3a66-20261221-011534.exe"
}
if (-not $PatchFile) {
    $PatchFile = Join-Path $PSScriptRoot "mt19937-engine.patch"
}
if (-not $CanaryPatchFile) {
    $CanaryPatchFile = Join-Path $PSScriptRoot "mt19937-canary-tests.patch"
}
$BArmExe = Join-Path $RepoRoot "target\debug\tensorlab.exe"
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

# Run a native command, stream both streams as plain text (5.1 turns bare
# stderr redirection into NativeCommandError), return $LASTEXITCODE.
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

# ---------------------------------------------------------------- preflight
Write-Section "0. Environment"
Write-Host ("repo          = " + $RepoRoot)
Write-Host ("arm A exe     = " + $AArmExe)
Write-Host ("arm B exe     = " + $BArmExe)
Write-Host ("engine patch  = " + $PatchFile)
Write-Host ("canary patch  = " + $CanaryPatchFile)
Write-Host ("psversion     = " + $PSVersionTable.PSVersion.ToString())

if (-not (Test-Path (Join-Path $RepoRoot "Cargo.toml"))) {
    Write-Host "Cargo.toml not found, RepoRoot looks wrong" -ForegroundColor Red
    exit 2
}
if (-not (Test-Path $AArmExe)) {
    Write-Host ""
    Write-Host ("Arm A executable missing: " + $AArmExe) -ForegroundColor Red
    Write-Host "Arm A must be the PRE-CHANGE frozen build (HEAD 466f6be)." -ForegroundColor Red
    Write-Host "Either put it at the default path above or pass -AArmExe <path>." -ForegroundColor Red
    Write-Host "INCONCLUSIVE: nothing was checked." -ForegroundColor Red
    exit 2
}
Add-Pass ("arm A executable found: " + $AArmExe)

# Arm B must already carry the engine; the script never patches the tree.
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

# Reusing the existing target dir is the whole point: a fresh CARGO_TARGET_DIR
# would rebuild HDF5 and hit the CMake generator problem again.
$repoTarget = (Join-Path $RepoRoot "target")
if ($env:CARGO_TARGET_DIR) {
    $configuredTarget = [System.IO.Path]::GetFullPath($env:CARGO_TARGET_DIR)
    $expectedTarget = [System.IO.Path]::GetFullPath($repoTarget)
    Write-Host ("CARGO_TARGET_DIR = " + $configuredTarget)
    if ($configuredTarget.TrimEnd("\", "/") -ne $expectedTarget.TrimEnd("\", "/")) {
        Write-Host "CARGO_TARGET_DIR points outside the repo target dir." -ForegroundColor Red
        Write-Host "That forces a fresh HDF5 build. Unset it (or set it to the repo target) and retry." -ForegroundColor Red
        exit 2
    }
}
if ($env:CMAKE_GENERATOR) {
    Write-Host ("CMAKE_GENERATOR  = " + $env:CMAKE_GENERATOR)
}

# ---------------------------------------------------------------- probe
Write-Section "1. Probe script"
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

# ---------------------------------------------------------------- C2 (arm A half)
Write-Section "2. C2: arm A (pre-change exe) default LCG stream"
Clear-RngEngineEnv
$aVersion = @(& $AArmExe version 2>&1 | ForEach-Object { "$_" })
foreach ($line in $aVersion) {
    Write-Host ("arm A version: " + $line)
}
$outA = Invoke-Probe $AArmExe "arm A"
$mapA = ConvertFrom-ProbeOutput $outA
$null = Compare-ArmValues "A" $mapA $ExpectedA $ExpectedAShape

# ---------------------------------------------------------------- build arm B
Write-Section "3. Build arm B incrementally in the existing target dir"
if (-not (Get-Command cargo -ErrorAction SilentlyContinue)) {
    Write-Host "cargo not found, arm B cannot be built (INCONCLUSIVE)" -ForegroundColor Red
    exit 2
}
if (-not $SkipBuild) {
    $rc = Invoke-Checked "cargo" @("build", "-p", "tl-cli") $RepoRoot
    if ($rc -ne 0) {
        Write-Host ""
        Write-Host "arm B build failed (INCONCLUSIVE)." -ForegroundColor Red
        Write-Host "If the failure is the HDF5 step rejecting the CMake generator," -ForegroundColor Red
        Write-Host "switch to Ninja and rebuild incrementally in the same target dir:" -ForegroundColor Red
        Write-Host '  $env:CMAKE_GENERATOR = "Ninja"' -ForegroundColor Red
        Write-Host "  cargo build -p tl-cli" -ForegroundColor Red
        Write-Host "Do not point CARGO_TARGET_DIR at a fresh directory." -ForegroundColor Red
        exit 2
    }
    Add-Pass "arm B incremental build finished"
}
if (-not (Test-Path $BArmExe)) {
    Write-Host ("arm B binary missing: " + $BArmExe) -ForegroundColor Red
    Write-Host "Run without -SkipBuild first (INCONCLUSIVE)." -ForegroundColor Red
    exit 2
}
Add-Pass ("arm B binary found: " + $BArmExe)

# ---------------------------------------------------------------- C1
Write-Section "4. C1: offline pure-algorithm tests on arm B"
if ($bHasCanary) {
    Clear-RngEngineEnv
    $rc = Invoke-Checked "cargo" @("test", "-p", "runmat-runtime", "--lib", "mt19937_engine_matches_matlab_reference_state", "--", "--nocapture") $RepoRoot
    $passed = Get-TestsPassed
    if ($rc -ne 0 -or $passed -lt 1) {
        Add-Fail ("C1 offline engine 4x624 comparison failed (rc=" + $rc + ", passed=" + $passed + ")")
    }
    else {
        Add-Pass ("C1 offline engine 4x624 comparison (" + $passed + " passed)")
    }
    $rc = Invoke-Checked "cargo" @("test", "-p", "runmat-runtime", "--lib", "skip_uniforms_matches_sequential_draws_for_both_engines") $RepoRoot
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

# ---------------------------------------------------------------- C2 (arm B half)
Write-Section "5. C2: arm B with the env var cleared still produces the LCG stream"
Clear-RngEngineEnv
$outB0 = Invoke-Probe $BArmExe "arm B default"
$mapB0 = ConvertFrom-ProbeOutput $outB0
$null = Compare-ArmValues "B-default" $mapB0 $ExpectedA $ExpectedAShape

$rc = Invoke-Checked "cargo" @("test", "-p", "runmat-runtime", "--lib", "stats::random", "--", "--test-threads=1") $RepoRoot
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
        $rc = Invoke-Checked "cargo" @("test", "-p", "runmat-runtime", "--lib", "rand_host_stream_matches_matlab_r2026a_twister", "--", "--ignored", "--nocapture") $RepoRoot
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
    $outB = Invoke-Probe $BArmExe "arm B twister"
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
Remove-Item $probe -ErrorAction SilentlyContinue
Write-Host "probe script removed (arm A exe and arm B target dir were only read)"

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

<#
    TL-L2-RAND-TWISTER-PARITY two-arm acceptance test (probe only, no cargo test).

    Target: Windows PowerShell 5.1 and PowerShell 7+. Pure ASCII, CRLF, no BOM,
    no PS7-only syntax. Native stderr is captured with Continue + "2>&1 |
    ForEach-Object"; success is judged only by $LASTEXITCODE.

    Why no `cargo test`: the vendored test target of runmat-runtime does not
    compile on this machine (missing dev-deps: runmat_accelerate, tempfile,
    axum, matfile, wgpu; 324 errors). That is registered as engineering debt,
    not fixed here. All evidence below comes from running the real binary and
    comparing printed values, plus a word-by-word state dump against the MATLAB
    fixture.

    Arms (no worktree, no apply/revert inside this script):
      * Arm A = a PRE-CHANGE frozen executable, by default
          target\artifacts\tensorlab-c7aa3a66-20261221-011534.exe
        (built from HEAD 466f6be). Override with -AArmExe. Missing => exit 2.
        Arm A keeps the old LCG stream and is never used for state comparison.
      * Arm B = the user's current tree with the engine-only patch applied. The
        script runs an INCREMENTAL `cargo build -p tl-cli` inside the existing
        `target` directory (reuses the already-built HDF5), then runs
        target\debug\tensorlab.exe with RUNMAT_RNG_ENGINE=twister.

    Checks:
      C2  default stream unchanged: arm A probe (env cleared) and arm B probe
          (env cleared) must both equal the recorded LCG table and each other
      C1+C3 (merged)  state level: for seeds 0, 1, 42, 20261211 the probe dumps
          the 625-word rng state; words 0..623 must match
          tests/fixtures/rand_r2026a/rand_states_4x624_20261221-192345.csv
          byte for byte, and element 625 (index field) must be 624
      C4  arm B with RUNMAT_RNG_ENGINE=twister: state shape 625x1, first rand
          values match MATLAB, and differ from arm A

    Usage:
      git apply docs/review/2026-12-21-rand-twister-state-parity/mt19937-engine.patch
      powershell -NoProfile -ExecutionPolicy Bypass -File docs\review\2026-12-21-rand-twister-state-parity\two_arm_accept.ps1

    If the incremental build still re-runs the HDF5 step and CMake rejects the
    "Visual Studio 18 2026" generator, switch the generator to Ninja and rebuild
    in the same target dir, then re-run with -SkipBuild:
      $env:CMAKE_GENERATOR = "Ninja"
      cargo build -p tl-cli

    Exit codes: 0 = all checks PASS; 1 = at least one FAIL;
    2 = missing precondition / build problem (INCONCLUSIVE).
#>
[CmdletBinding()]
param(
    [string]$RepoRoot = "",
    [string]$AArmExe = "",
    [string]$PatchFile = "",
    [string]$Fixture = "",
    [switch]$SkipBuild
)

# Version marker so a stale copy is obvious at a glance.
Write-Host "PROBE_SCRIPT_VERSION=probe-only-2026-12-22"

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

# Arm B (MATLAB R2026a rng(s,'twister'); rand): first values from the same
# MATLAB session that produced tests/fixtures/rand_r2026a/.
$ExpectedB = [ordered]@{
    "seed0.a1"        = 0.81472368639317894
    "seed1.a1"        = 0.417022004702574
    "seed42.a1"       = 0.37454011884736249
    "seed20261211.a1" = 0.57348462456004323
    "default.a1"      = 0.81472368639317894
}
$ExpectedBShape = "625x1"

$StateSeeds = @("0", "1", "42", "20261211")
$StateWidth = 625
$StateWords = 624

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
if (-not $Fixture) {
    $Fixture = Join-Path $RepoRoot "tests\fixtures\rand_r2026a\rand_states_4x624_20261221-192345.csv"
}
$BArmExe = Join-Path $RepoRoot "target\debug\tensorlab.exe"
$Marker = "TL-RAND-TWISTER-ARM"
$randomRel = "third_party/runmat/runmat-runtime/src/builtins/common/random.rs"

$script:Failures = New-Object System.Collections.Generic.List[string]
$script:LastOutput = @()
$script:StateFormatError = $false
$script:StateBadLine = ""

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

function Invoke-Probe([string]$binary, [string]$probePath, [string]$name) {
    $lines = @(& $binary run $probePath 2>&1 | ForEach-Object { "$_" })
    $rc = $LASTEXITCODE
    Write-Host ("--- probe " + $name + " (exit " + $rc + ")")
    if ($name -like "*state*") {
        Write-Host ("    " + $lines.Count + " output line(s), first 3 shown below")
        $head = @($lines | Select-Object -First 3)
        foreach ($line in $head) {
            Write-Host ("    " + $line)
        }
    }
    else {
        foreach ($line in $lines) {
            Write-Host $line
        }
    }
    if ($rc -ne 0) {
        Add-Fail ("probe " + $name + " exited with " + $rc)
    }
    if (-not ($lines -contains $Marker)) {
        Add-Fail ("probe " + $name + " did not reach the end marker (early failure)")
    }
    return @($lines)
}

# ---------------------------------------------------------------- fixture
function Read-Fixture([string]$path) {
    $lines = @(Get-Content -Path $path)
    $words = @{}
    $rows = 0
    for ($i = 1; $i -lt $lines.Count; $i++) {
        $line = $lines[$i].Trim()
        if (-not $line) {
            continue
        }
        $parts = $line.Split(",")
        if ($parts.Count -lt 3) {
            Add-Fail ("fixture line " + ($i + 1) + " is malformed: " + $line)
            continue
        }
        $seed = $parts[0].Trim()
        $index = [int]$parts[1].Trim()
        $word = [long]$parts[2].Trim()
        if (-not $words.ContainsKey($seed)) {
            $words[$seed] = New-Object "System.Int64[]" $StateWords
        }
        if ($index -lt 0 -or $index -ge $StateWords) {
            Add-Fail ("fixture word index out of range at line " + ($i + 1))
            continue
        }
        $words[$seed][$index] = $word
        $rows++
    }
    return @{ Words = $words; Rows = $rows }
}

# ---------------------------------------------------------------- state dump
function ConvertFrom-StateDump([string[]]$lines) {
    $blocks = New-Object System.Collections.ArrayList
    $current = $null
    foreach ($line in $lines) {
        $trimmed = $line.Trim()
        if ($trimmed -eq "state.begin") {
            $current = @{
                Seed = ""
                Width = ""
                Len = 0
                Words = (New-Object System.Collections.ArrayList)
            }
            continue
        }
        if ($trimmed -eq "state.end") {
            if ($current) {
                [void]$blocks.Add($current)
            }
            $current = $null
            continue
        }
        if (-not $current) {
            continue
        }
        if ($trimmed.StartsWith("state.seed=")) {
            $current.Seed = $trimmed.Substring(11).Trim()
            continue
        }
        if ($trimmed.StartsWith("state.width=")) {
            $current.Width = $trimmed.Substring(12).Trim()
            continue
        }
        if ($trimmed.StartsWith("state.len=")) {
            $current.Len = [int]$trimmed.Substring(10).Trim()
            continue
        }
        if ($trimmed.StartsWith("state.w=")) {
            $text = $trimmed.Substring(8).Trim()
            if ($text -notmatch "^\d+$") {
                $script:StateFormatError = $true
                if (-not $script:StateBadLine) {
                    $script:StateBadLine = $trimmed
                }
                continue
            }
            [void]$current.Words.Add([long]$text)
            continue
        }
    }
    return $blocks
}

function Show-StateDumpHints([string]$reason) {
    Write-Host ("  dump diagnostics: " + $reason) -ForegroundColor Yellow
    Write-Host "  - no state block at all? the probe stopped before 'state.begin': look for an m-script error in the output above (rng(seed,'twister') rejected, missing size/for support)"
    Write-Host "  - 'state.w' lines are not plain digits? the build cannot format the word value; change the probe line to fprintf('state.w=%d\n', ...) and rerun"
    Write-Host "  - width is not 625x1? RUNMAT_RNG_ENGINE was not twister for this run, or the engine patch is not active in this build"
    Write-Host "  - fewer words than state.len? the loop stopped early; compare state.len with the number of state.w lines"
    Write-Host "  - seed block missing? check that the seeds line in the probe still lists 0, 1, 42, 20261211"
}

function Compare-StateDump($blocks, $fixture) {
    # Normalise: a function that returns one element unrolls to a single object.
    $blocks = @($blocks)
    if ($blocks.Count -ne $StateSeeds.Count) {
        Add-Fail ("state dump produced " + $blocks.Count + " block(s), expected " + $StateSeeds.Count)
        Show-StateDumpHints "block count mismatch"
        return
    }
    $matchedSeeds = 0
    $matchedWords = 0
    foreach ($seed in $StateSeeds) {
        $block = $blocks | Where-Object { $_.Seed -eq $seed } | Select-Object -First 1
        if (-not $block) {
            Add-Fail ("state dump lacks seed " + $seed)
            Show-StateDumpHints "seed missing"
            continue
        }
        if ($block.Width -ne "625x1") {
            Add-Fail ("seed " + $seed + ": state width " + $block.Width + " != 625x1")
            Show-StateDumpHints "width mismatch"
            continue
        }
        if ($block.Len -ne $StateWidth -or $block.Words.Count -ne $StateWidth) {
            Add-Fail ("seed " + $seed + ": " + $block.Words.Count + " word(s) dumped, state.len=" + $block.Len + ", expected " + $StateWidth)
            Show-StateDumpHints "word count mismatch"
            continue
        }
        $indexField = $block.Words[$StateWidth - 1]
        if ($indexField -ne $StateWords) {
            Add-Fail ("seed " + $seed + ": index field (element 625) = " + $indexField + ", expected " + $StateWords)
        }
        $mismatch = -1
        $got = 0
        $want = 0
        for ($i = 0; $i -lt $StateWords; $i++) {
            $expectedWord = $fixture.Words[$seed][$i]
            if ($block.Words[$i] -ne $expectedWord) {
                $mismatch = $i
                $got = $block.Words[$i]
                $want = $expectedWord
                break
            }
        }
        if ($mismatch -ge 0) {
            Add-Fail ("seed " + $seed + ": word[" + $mismatch + "] got " + $got + " expected " + $want)
            $lo = [Math]::Max(0, $mismatch - 2)
            $hi = [Math]::Min($StateWords - 1, $mismatch + 2)
            for ($i = $lo; $i -le $hi; $i++) {
                Write-Host ("    dumped[" + $i + "]=" + $block.Words[$i] + " fixture[" + $i + "]=" + $fixture.Words[$seed][$i]) -ForegroundColor Yellow
            }
            Show-StateDumpHints "word mismatch"
            continue
        }
        $matchedSeeds++
        $matchedWords += $StateWords
        Add-Pass ("seed " + $seed + ": 624 words + index field match the MATLAB fixture")
    }
    if ($matchedSeeds -eq $StateSeeds.Count) {
        Add-Pass ("state level: " + $matchedWords + "/" + ($StateSeeds.Count * $StateWords) + " words and 4/4 index fields match")
    }
}

# ---------------------------------------------------------------- preflight
Write-Section "0. Environment"
Write-Host ("repo          = " + $RepoRoot)
Write-Host ("arm A exe     = " + $AArmExe)
Write-Host ("arm B exe     = " + $BArmExe)
Write-Host ("engine patch  = " + $PatchFile)
Write-Host ("fixture       = " + $Fixture)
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

if (-not (Test-Path $Fixture)) {
    Write-Host ("fixture missing: " + $Fixture + " (INCONCLUSIVE)") -ForegroundColor Red
    exit 2
}

$armBRandom = Join-Path $RepoRoot $randomRel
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

# Reusing the existing target dir is the point: a fresh CARGO_TARGET_DIR would
# rebuild HDF5 and hit the CMake generator problem again.
$repoTarget = Join-Path $RepoRoot "target"
if ($env:CARGO_TARGET_DIR) {
    $configuredTarget = [System.IO.Path]::GetFullPath($env:CARGO_TARGET_DIR)
    $expectedTarget = [System.IO.Path]::GetFullPath($repoTarget)
    Write-Host ("CARGO_TARGET_DIR = " + $configuredTarget)
    if ($configuredTarget.TrimEnd("\", "/") -ne $expectedTarget.TrimEnd("\", "/")) {
        Write-Host "CARGO_TARGET_DIR points outside the repo target dir." -ForegroundColor Red
        Write-Host "That forces a fresh HDF5 build. Unset it and retry." -ForegroundColor Red
        exit 2
    }
}
if ($env:CMAKE_GENERATOR) {
    Write-Host ("CMAKE_GENERATOR  = " + $env:CMAKE_GENERATOR)
}

# ---------------------------------------------------------------- probes
Write-Section "1. Probe scripts"
$tempDir = $env:TEMP
if (-not $tempDir) {
    $tempDir = [System.IO.Path]::GetTempPath()
}
$probeFirst = Join-Path $tempDir ("tl_rand_first_" + [guid]::NewGuid().ToString("N").Substring(0, 8) + ".m")
$firstLines = @(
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
Set-Content -Path $probeFirst -Value $firstLines -Encoding ASCII

$probeState = Join-Path $tempDir ("tl_rand_state_" + [guid]::NewGuid().ToString("N").Substring(0, 8) + ".m")
$stateLines = @(
    'seeds = [0 1 42 20261211];',
    'for i = 1:4',
    "  rng(seeds(i), 'twister');",
    '  s = rng;',
    '  sz = size(s.State);',
    '  n = sz(1) * sz(2);',
    "  fprintf('state.begin\n');",
    "  fprintf('state.seed=%d\n', seeds(i));",
    "  fprintf('state.width=%dx%d\n', sz(1), sz(2));",
    "  fprintf('state.len=%d\n', n);",
    '  for k = 1:n',
    "    fprintf('state.w=%.0f\n', s.State(k));",
    '  end',
    "  fprintf('state.end\n');",
    'end',
    "fprintf('$Marker\n');"
)
Set-Content -Path $probeState -Value $stateLines -Encoding ASCII
if (-not (Test-Path $probeFirst) -or -not (Test-Path $probeState)) {
    Write-Host ("probe scripts could not be written under " + $tempDir) -ForegroundColor Red
    Write-Host "Check TEMP / TMP and permissions, then re-run (INCONCLUSIVE)." -ForegroundColor Red
    exit 2
}
Write-Host ("first probe = " + $probeFirst)
Write-Host ("state probe = " + $probeState)

# ---------------------------------------------------------------- build arm B
Write-Section "2. Build arm B incrementally in the existing target dir"
if (-not (Get-Command cargo -ErrorAction SilentlyContinue)) {
    Write-Host "cargo not found, arm B cannot be built (INCONCLUSIVE)" -ForegroundColor Red
    exit 2
}
if (-not $SkipBuild) {
    $rc = Invoke-Checked "cargo" @("build", "-p", "tl-cli") $RepoRoot
    if ($rc -ne 0) {
        Write-Host ""
        Write-Host "arm B build failed (INCONCLUSIVE)." -ForegroundColor Red
        Write-Host "If the HDF5 step rejects the CMake generator, switch to Ninja and rebuild in place:" -ForegroundColor Red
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

# ---------------------------------------------------------------- C2
Write-Section "3. C2: default stream unchanged (env var cleared)"
Clear-RngEngineEnv

$aVersion = @(& $AArmExe version 2>&1 | ForEach-Object { "$_" })
foreach ($line in $aVersion) {
    Write-Host ("arm A version: " + $line)
}
$outA = Invoke-Probe $AArmExe $probeFirst "arm A default"
$mapA = ConvertFrom-ProbeOutput $outA
$null = Compare-ArmValues "A" $mapA $ExpectedA $ExpectedAShape

$outB0 = Invoke-Probe $BArmExe $probeFirst "arm B default (env cleared)"
$mapB0 = ConvertFrom-ProbeOutput $outB0
$null = Compare-ArmValues "B-default" $mapB0 $ExpectedA $ExpectedAShape

if ($mapA.ContainsKey("seed0.a1") -and $mapB0.ContainsKey("seed0.a1")) {
    $sameStream = $true
    foreach ($key in $ExpectedA.Keys) {
        if (-not ($mapA.ContainsKey($key) -and $mapB0.ContainsKey($key))) {
            $sameStream = $false
            continue
        }
        if ((Get-DoubleBits $mapA[$key]) -ne (Get-DoubleBits $mapB0[$key])) {
            $sameStream = $false
            Add-Fail ("C2 " + $key + ": arm A " + $mapA[$key] + " != arm B default " + $mapB0[$key])
        }
    }
    if ($sameStream) {
        Add-Pass "C2 arm A and arm B default produce bit-identical LCG values"
    }
}

# ---------------------------------------------------------------- C1 + C3
Write-Section "4. C1+C3 (merged): 4x624 rng state vs MATLAB fixture"
$fixtureData = Read-Fixture $Fixture
if ($fixtureData.Rows -ne ($StateSeeds.Count * $StateWords)) {
    Add-Fail ("fixture has " + $fixtureData.Rows + " word rows, expected " + ($StateSeeds.Count * $StateWords))
}
else {
    Add-Pass ("fixture loaded: " + $fixtureData.Rows + " words, " + $fixtureData.Words.Count + " seed(s)")
}

$env:RUNMAT_RNG_ENGINE = "twister"
try {
    $outState = Invoke-Probe $BArmExe $probeState "arm B state"
    $blocks = @(ConvertFrom-StateDump $outState)
    if ($script:StateFormatError) {
        Add-Fail ("state dump has a non-numeric word line: " + $script:StateBadLine)
        Show-StateDumpHints "word parsing failed"
    }
    Compare-StateDump $blocks $fixtureData

    # ------------------------------------------------------------ C4
    Write-Section "5. C4: arm B rng state 625x1 + rand first values vs MATLAB"
    $outB = Invoke-Probe $BArmExe $probeFirst "arm B twister"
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
Write-Section "6. Cleanup"
Remove-Item $probeFirst -ErrorAction SilentlyContinue
Remove-Item $probeState -ErrorAction SilentlyContinue
Write-Host "probe scripts removed (arm A exe and arm B target dir were only read)"

# ---------------------------------------------------------------- summary
Write-Section "Result"
if ($script:Failures.Count -eq 0) {
    Write-Host "ALL CHECKS PASS (C1+C3, C2, C4)" -ForegroundColor Green
    exit 0
}
Write-Host ("failures: " + $script:Failures.Count) -ForegroundColor Red
foreach ($failure in $script:Failures) {
    Write-Host ("  - " + $failure) -ForegroundColor Red
}
exit 1

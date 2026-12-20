<#
.SYNOPSIS
  TensorLab Windows acceptance collector for the 2026-12-20 acceptance package.

.DESCRIPTION
  Runs the Windows-side acceptance sequence on the authoritative tree
  (default repo root = three levels above this script) and collects every raw
  output into one return folder with timestamped names.

  Evidence basis (repo-relative paths):
    docs/review/2026-12-03-...v3.1.md section 9 item 1
      -> rerun tools/gates.ps1 -Stage all on the new HEAD and return the raw file.
    tools/gates.ps1
      -> stages fmt/layers/test/compare/gui/asserts/all; exit 0 PASS / 1 FAIL /
         3 INCONCLUSIVE; SKIP is never PASS.
    docs/testing/frozen-rerun-runbook.md
      -> full toolbox compare MUST use the frozen artifact exe + win64 MATLAB:
         node tests/toolbox_compare.mjs --tensorlab <frozen.exe>
              --matlab "D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe"
              --timeout 60 --ml-chunk 200
         Do NOT use "gates.ps1 -Stage compare" for the frozen rerun (it rebuilds).
    docs/testing/artifact-freeze.md
      -> freeze target\debug\tensorlab.exe into target\artifacts\ before gating;
         verify mtime stable for >=10s; never overwrite artifacts; append-only ledger.
    docs/review/2026-12-11-l2-rand-twister-parity/RAND-PARITY-R1-ML-BASELINE.md
      -> 4 seeds x 624 MT19937 words reference (seeds 0,1,42,20261211).

  This script:
    * does NOT modify product source code;
    * does NOT git add/commit/push;
    * does NOT auto-append docs/testing/exe-ledger.md (it writes a row fragment
      for human review; the ledger is append-only);
    * records SKIP / INCONCLUSIVE honestly; it never prints a fake PASS.

  Compatibility: Windows PowerShell 5.1. This file is intentionally ASCII-only
  (PS 5.1 reads a BOM-less UTF-8 file containing non-ASCII as ANSI).

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\Invoke-WindowsAcceptance.ps1

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\Invoke-WindowsAcceptance.ps1 `
    -MatlabExe "D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe" `
    -Browser "C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe" -Zip

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\Invoke-WindowsAcceptance.ps1 -SkipGatesAll
#>
[CmdletBinding()]
param(
    [string]$RepoRoot = '',
    [string]$Stamp = '',
    [string]$OutDir = '',
    [string]$MatlabExe = '',
    [string]$Browser = '',
    [string]$MatlabRefDir = '',
    [switch]$SkipGatesAll,
    [switch]$KeepSystemTemp,
    [switch]$Zip
)

$ErrorActionPreference = 'Continue'

# ---------------------------------------------------------------------------
# Paths and small helpers
# ---------------------------------------------------------------------------

if (-not $Stamp) { $Stamp = Get-Date -Format 'yyyyMMdd-HHmmss' }

if (-not $RepoRoot) {
    # $PSScriptRoot = <root>\docs\review\2026-12-20-windows-acceptance\
    # Up three levels: package dir -> review -> docs -> <root>.
    $RepoRoot = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot))
}
$RepoRoot = [System.IO.Path]::GetFullPath($RepoRoot)

if (-not (Test-Path -LiteralPath (Join-Path $RepoRoot 'tools\gates.ps1'))) {
    throw "RepoRoot invalid: tools\gates.ps1 not found under '$RepoRoot'. Pass -RepoRoot explicitly."
}
if (-not (Test-Path -LiteralPath (Join-Path $RepoRoot 'Cargo.toml'))) {
    throw "RepoRoot invalid: Cargo.toml not found under '$RepoRoot'."
}
Set-Location -LiteralPath $RepoRoot

if (-not $OutDir) { $OutDir = Join-Path $RepoRoot (Join-Path 'acceptance-return' $Stamp) }
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

# tools\run-gates.ps1 (2026-12-11 era) redirected TEMP/TMP to <root>\target\tmp
# because the C: drive was full on that machine. Mirror that workaround by
# default; disable with -KeepSystemTemp.
$OriginalTemp = $env:TEMP
if (-not $KeepSystemTemp) {
    $RepoTemp = Join-Path $RepoRoot 'target\tmp'
    New-Item -ItemType Directory -Force -Path $RepoTemp | Out-Null
    $env:TEMP = $RepoTemp
    $env:TMP = $RepoTemp
}

$script:Steps = New-Object System.Collections.ArrayList

function Write-Utf8NoBom {
    param([string]$Path, [string]$Text)
    $enc = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($Path, $Text, $enc)
}

function Find-FirstExisting {
    param([string[]]$Candidates)
    foreach ($p in $Candidates) {
        if ($p -and (Test-Path -LiteralPath $p)) { return $p }
    }
    return $null
}

function Resolve-ToolExe {
    param([string]$CommandName, [string[]]$Candidates)
    $c = Get-Command $CommandName -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($c) {
        if ($c.Path) { return $c.Path }
        if ($c.Source) { return $c.Source }
    }
    return (Find-FirstExisting $Candidates)
}

function Get-NativeText {
    param([string]$File, [string[]]$ArgList = @())
    if (-not $File -or -not (Test-Path -LiteralPath $File)) { return '<not found>' }
    try {
        $out = & $File @ArgList 2>&1
        $txt = ($out | Out-String).Trim()
        if ([string]::IsNullOrWhiteSpace($txt)) { return '<no output>' }
        return $txt
    } catch {
        return '<error: ' + $_.Exception.Message + '>'
    }
}

function Add-StepRecord {
    param(
        [string]$Seq, [string]$Name, [string]$Status,
        [string]$ExitCode = '', [string]$StdOutLog = '', [string]$StdErrLog = '',
        [double]$DurationSec = -1, [string]$Note = '', [string]$ProcessId = ''
    )
    $rec = [pscustomobject][ordered]@{
        seq         = $Seq
        name        = $Name
        status      = $Status
        exitCode    = $ExitCode
        started     = (Get-Date).ToString('yyyy-MM-ddTHH:mm:sszzz')
        ended       = ''
        durationSec = $DurationSec
        processId   = $ProcessId
        stdoutLog   = $StdOutLog
        stderrLog   = $StdErrLog
        note        = $Note
    }
    [void]$script:Steps.Add($rec)
    return $rec
}

function Update-StepRecord {
    param($Rec, [string]$Status, [string]$ExitCode, [double]$DurationSec, [string]$Note = '')
    $Rec.status = $Status
    $Rec.exitCode = $ExitCode
    $Rec.ended = (Get-Date).ToString('yyyy-MM-ddTHH:mm:sszzz')
    $Rec.durationSec = [math]::Round($DurationSec, 1)
    if ($Note) { $Rec.note = $Note }
}

function Invoke-Captured {
    param(
        [string]$Seq,
        [string]$Name,
        [string]$FilePath,
        [string]$ArgLine = '',
        [string]$OutLog,
        [string]$ErrLog,
        [string]$WorkDir = '',
        [string]$UnavailableStatus = 'SKIP',
        [string]$UnavailableNote = '',
        [switch]$MapGateExit
    )
    if (-not $WorkDir) { $WorkDir = $script:RepoRoot }

    if (-not $FilePath -or -not (Test-Path -LiteralPath $FilePath)) {
        return (Add-StepRecord -Seq $Seq -Name $Name -Status $UnavailableStatus `
            -StdOutLog $OutLog -StdErrLog $ErrLog -Note $UnavailableNote)
    }

    $rec = Add-StepRecord -Seq $Seq -Name $Name -Status 'RUNNING' `
        -StdOutLog $OutLog -StdErrLog $ErrLog
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $code = $null
    $pidVal = ''
    try {
        $spParams = @{
            FilePath               = $FilePath
            WorkingDirectory       = $WorkDir
            NoNewWindow            = $true
            Wait                   = $true
            PassThru               = $true
            RedirectStandardOutput = $OutLog
            RedirectStandardError  = $ErrLog
        }
        if ($ArgLine) { $spParams.ArgumentList = $ArgLine }
        $p = Start-Process @spParams
        $code = $p.ExitCode
        $pidVal = [string]$p.Id
    } catch {
        $sw.Stop()
        Update-StepRecord -Rec $rec -Status 'FAIL' -ExitCode 'SPAWN-ERROR' `
            -DurationSec $sw.Elapsed.TotalSeconds -Note $_.Exception.Message
        return $rec
    }
    $sw.Stop()
    $rec.processId = $pidVal

    $status = 'PASS'
    $note = ''
    if ($MapGateExit) {
        switch ($code) {
            0 { $status = 'PASS' }
            1 { $status = 'FAIL' }
            3 { $status = 'INCONCLUSIVE'; $note = 'gates.ps1 exit 3 = INCONCLUSIVE (SKIP present or 0 PASS), see raw summary' }
            default { $status = 'FAIL'; $note = "unmapped gates exit code $code" }
        }
    } else {
        if ($code -ne 0) { $status = 'FAIL' }
    }
    Update-StepRecord -Rec $rec -Status $status -ExitCode ([string]$code) `
        -DurationSec $sw.Elapsed.TotalSeconds -Note $note
    return $rec
}

function Copy-IfExists {
    param([string]$Src, [string]$Dst)
    if (Test-Path -LiteralPath $Src) {
        $dstParent = Split-Path -Parent $Dst
        if ($dstParent -and -not (Test-Path -LiteralPath $dstParent)) {
            New-Item -ItemType Directory -Force -Path $dstParent | Out-Null
        }
        Copy-Item -LiteralPath $Src -Destination $Dst -Recurse
        return $true
    }
    return $false
}

# ---------------------------------------------------------------------------
# Tool discovery (PATH + the same fallback locations gates.ps1 uses, plus the
# MinGit location observed on this machine in the 2026-12-09 addendum).
# ---------------------------------------------------------------------------

$GitExe = Resolve-ToolExe 'git.exe' @(
    'D:\Program Files\Git\cmd\git.exe',
    'C:\Program Files\Git\cmd\git.exe',
    (Join-Path $env:USERPROFILE 'scoop\shims\git.exe'),
    (Join-Path $env:LOCALAPPDATA 'TensorLab\tools\MinGit\cmd\git.exe'),
    (Join-Path $RepoRoot 'tools\MinGit\cmd\git.exe')
)

$CargoExe = Resolve-ToolExe 'cargo.exe' @(
    (Join-Path $env:USERPROFILE '.cargo\bin\cargo.exe')
)
$RustcExe = Resolve-ToolExe 'rustc.exe' @(
    (Join-Path $env:USERPROFILE '.cargo\bin\rustc.exe')
)
if ($CargoExe) {
    $cargoDir = Split-Path -Parent $CargoExe
    if (($env:PATH -split ';') -notcontains $cargoDir) { $env:PATH = $cargoDir + ';' + $env:PATH }
}

$NodeExe = Resolve-ToolExe 'node.exe' @(
    'C:\Program Files\nodejs\node.exe',
    'D:\Program Files\nodejs\node.exe'
)
if (-not $NodeExe) {
    $wbRoot = Join-Path $env:USERPROFILE '.workbuddy\binaries\node\versions'
    if (Test-Path -LiteralPath $wbRoot) {
        $wb = Get-ChildItem -LiteralPath $wbRoot -Filter node.exe -Recurse -ErrorAction SilentlyContinue |
            Sort-Object FullName -Descending | Select-Object -First 1
        if ($wb) { $NodeExe = $wb.FullName }
    }
}

if ($MatlabExe) {
    if (-not (Test-Path -LiteralPath $MatlabExe)) {
        Write-Warning "Supplied -MatlabExe does not exist: $MatlabExe"
        $MatlabExe = $null
    }
} else {
    $MatlabExe = Find-FirstExisting @(
        'D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe',
        'C:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe'
    )
}
$MatlabWin64Ok = $false
if ($MatlabExe) {
    $MatlabWin64Ok = ($MatlabExe -match '\\bin\\win64\\MATLAB\.exe$')
}

if (-not $Browser) {
    $Browser = Find-FirstExisting @(
        'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe',
        'C:\Program Files\Microsoft\Edge\Application\msedge.exe',
        'C:\Program Files\Google\Chrome\Application\chrome.exe'
    )
}

# ---------------------------------------------------------------------------
# Step 00: environment / git / case-hash / toolbox-byte / process snapshots
# ---------------------------------------------------------------------------

$snapLines = New-Object System.Collections.Generic.List[string]
$snapLines.Add("TensorLab acceptance environment snapshot")
$snapLines.Add("stamp=$Stamp")
$snapLines.Add("generated=$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz')")
$snapLines.Add("repoRoot=$RepoRoot")
$snapLines.Add("outDir=$OutDir")
$snapLines.Add("host=$env:COMPUTERNAME user=$env:USERNAME")
$snapLines.Add("psVersion=$($PSVersionTable.PSVersion.ToString()) psEdition=$($PSVersionTable.PSEdition)")
$snapLines.Add("tempOriginal=$OriginalTemp")
$snapLines.Add("tempEffective=$env:TEMP")
$snapLines.Add("")
$snapLines.Add("[resolved tools]")
$snapLines.Add("git=$GitExe")
$snapLines.Add("cargo=$CargoExe")
$snapLines.Add("rustc=$RustcExe")
$snapLines.Add("node=$NodeExe")
$snapLines.Add("matlab=$MatlabExe (win64Path=$MatlabWin64Ok; runbook requires bin\win64\MATLAB.exe)")
$snapLines.Add("browser=$Browser")
$snapLines.Add("")
$snapLines.Add("[versions]")
$snapLines.Add("git:    " + (Get-NativeText $GitExe @('--version')))
$snapLines.Add("cargo:  " + (Get-NativeText $CargoExe @('--version')))
$snapLines.Add("rustc:  " + (Get-NativeText $RustcExe @('--version')))
$snapLines.Add("node:   " + (Get-NativeText $NodeExe @('--version')))
if ($MatlabExe) {
    $mv = (Get-Item -LiteralPath $MatlabExe).VersionInfo.ProductVersion
    $snapLines.Add("matlab file productVersion=$mv (R1 baseline recorded 26.1.0.3203278 / R2026a)")
}
if ($Browser) {
    $bv = (Get-Item -LiteralPath $Browser).VersionInfo.ProductVersion
    $snapLines.Add("browser file productVersion=$bv")
}
$snapLines.Add("")
$snapLines.Add("[disks]")
foreach ($dn in @('C', 'D', 'F')) {
    $root = "${dn}:\"
    if (Test-Path -LiteralPath $root) {
        try {
            $di = New-Object System.IO.DriveInfo($root)
            $freeGb = [math]::Round($di.AvailableFreeSpace / 1GB, 2)
            $totalGb = [math]::Round($di.TotalSize / 1GB, 2)
            $snapLines.Add("${dn}: free=${freeGb}GB total=${totalGb}GB (runbook threshold for F: is 5GB free, empirical)")
        } catch {
            $snapLines.Add("${dn}: <drive info error: $($_.Exception.Message)>")
        }
    } else {
        $snapLines.Add("${dn}: <not present>")
    }
}
$snapLines.Add("")
$snapLines.Add("[residual processes] (runbook: wait for them to finish, do NOT kill)")
try {
    $procs = Get-Process -ErrorAction SilentlyContinue |
        Where-Object { $_.ProcessName -match '^(cargo|rustc|link|lld-link|tensorlab|MATLAB|node)$' } |
        Select-Object Id, ProcessName, StartTime
    if ($procs) {
        foreach ($pr in $procs) {
            $st = ''
            try { $st = $pr.StartTime.ToString('yyyy-MM-dd HH:mm:ss') } catch { $st = '<start time denied>' }
            $snapLines.Add(("PID={0,-7} NAME={1,-12} START={2}" -f $pr.Id, $pr.ProcessName, $st))
        }
    } else {
        $snapLines.Add("<none>")
    }
} catch {
    $snapLines.Add("<process enumeration error: $($_.Exception.Message)>")
}
$snapPath = Join-Path $OutDir "00-env-snapshot-$Stamp.txt"
Write-Utf8NoBom -Path $snapPath -Text ($snapLines -join "`r`n")

# Structured env JSON
$envJson = [pscustomobject][ordered]@{
    stamp             = $Stamp
    generatedLocal    = (Get-Date).ToString('o')
    repoRoot          = $RepoRoot
    outDir            = $OutDir
    host              = $env:COMPUTERNAME
    user              = $env:USERNAME
    psVersion         = $PSVersionTable.PSVersion.ToString()
    psEdition         = $PSVersionTable.PSEdition
    tempOriginal      = $OriginalTemp
    tempEffective     = $env:TEMP
    tools = [pscustomobject][ordered]@{
        git    = $GitExe
        cargo  = $CargoExe
        rustc  = $RustcExe
        node   = $NodeExe
        matlab = $MatlabExe
        matlabWin64Path = $MatlabWin64Ok
        browser = $Browser
    }
    versions = [pscustomobject][ordered]@{
        git   = (Get-NativeText $GitExe @('--version'))
        cargo = (Get-NativeText $CargoExe @('--version'))
        rustc = (Get-NativeText $RustcExe @('--version'))
        node  = (Get-NativeText $NodeExe @('--version'))
        matlabFileVersion = $(if ($MatlabExe) { (Get-Item -LiteralPath $MatlabExe).VersionInfo.ProductVersion } else { $null })
        browserFileVersion = $(if ($Browser) { (Get-Item -LiteralPath $Browser).VersionInfo.ProductVersion } else { $null })
    }
}
Write-Utf8NoBom -Path (Join-Path $OutDir "00-env-snapshot-$Stamp.json") -Text ($envJson | ConvertTo-Json -Depth 6)

# Git snapshot
$gitLines = New-Object System.Collections.Generic.List[string]
$gitHead = ''
$gitBranch = ''
$dirtyCount = 0
if ($GitExe) {
    $gitHead = (Get-NativeText $GitExe @('-C', $RepoRoot, 'rev-parse', 'HEAD'))
    $gitBranch = (Get-NativeText $GitExe @('-C', $RepoRoot, 'rev-parse', '--abbrev-ref', 'HEAD'))
    $porcelain = & $GitExe -C $RepoRoot status --porcelain=v1 2>&1
    $porcelainTxt = ($porcelain | Out-String)
    if ($porcelainTxt) { $dirtyCount = ($porcelainTxt -split "`n" | Where-Object { $_.Trim() }).Count }
    $gitLines.Add("=== git rev-parse HEAD ===")
    $gitLines.Add($gitHead)
    $gitLines.Add("")
    $gitLines.Add("=== git rev-parse --abbrev-ref HEAD ===")
    $gitLines.Add($gitBranch)
    $gitLines.Add("")
    $gitLines.Add("=== git log -1 --oneline ===")
    $gitLines.Add((Get-NativeText $GitExe @('-C', $RepoRoot, 'log', '-1', '--oneline')))
    $gitLines.Add("")
    $gitLines.Add("=== git status --porcelain=v1 (dirtyCount=$dirtyCount) ===")
    $gitLines.Add($porcelainTxt.TrimEnd())
    $gitLines.Add("")
    $gitLines.Add("=== git diff --stat (unstaged) ===")
    $gitLines.Add((Get-NativeText $GitExe @('-C', $RepoRoot, 'diff', '--stat')))
    $gitLines.Add("")
    $gitLines.Add("=== git diff --cached --stat ===")
    $gitLines.Add((Get-NativeText $GitExe @('-C', $RepoRoot, 'diff', '--cached', '--stat')))
} else {
    $gitLines.Add("git executable not found; HEAD/status snapshot INCONCLUSIVE.")
}
Write-Utf8NoBom -Path (Join-Path $OutDir "00-git-snapshot-$Stamp.txt") -Text ($gitLines -join "`r`n")

# 32 case JSON hashes (runbook section 1 item 3)
$casesDir = Join-Path $RepoRoot 'tests\toolbox_cases'
$caseFiles = @(Get-ChildItem -LiteralPath $casesDir -Filter '*.json' -ErrorAction SilentlyContinue | Sort-Object Name)
$hashLines = New-Object System.Collections.Generic.List[string]
$hashLines.Add("tests/toolbox_cases/*.json SHA-256 snapshot at $(Get-Date -Format o)")
$hashLines.Add("fileCount=$($caseFiles.Count) (runbook section 1 item 3 requires all case JSONs hashed one by one; runbook section 4.1 cites shared16-rerun-scope.md section 6: 32 json / 458 functions / 3223 cases at the 2026-12-07 baseline. A different count on the current HEAD is case-set drift to explain, not an automatic failure.)")
$hashLines.Add("")
foreach ($f in $caseFiles) {
    $h = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash
    $hashLines.Add(("{0}  {1}  {2} bytes" -f $h, $f.Name, $f.Length))
}
$hashLines.Add("")
$hashLines.Add("[historical hash anchors from runbook section 1 item 3 (2026-12-07 build3 baseline). MATCH/DRIFT is informational for the current HEAD; it is not a pass/fail gate for the new-HEAD rerun.]")
$historicalCaseHashes = [ordered]@{
    'control.json'      = '49B44547738288BD5A0E4120960E89CFAEEABA0ABC1AC6FA5CBC9C868D4D7CB9'
    'optimization.json' = '1564B5601B9796A73AEBD9460349EFA4F1A12EC0E7D573C616C72DBB57ACC2B6'
}
foreach ($key in $historicalCaseHashes.Keys) {
    $expected = $historicalCaseHashes[$key]
    $cf = $caseFiles | Where-Object { $_.Name -eq $key } | Select-Object -First 1
    if ($cf) {
        $cur = (Get-FileHash -LiteralPath $cf.FullName -Algorithm SHA256).Hash
        if ($cur -eq $expected) {
            $hashLines.Add("$key : MATCH current=$cur")
        } else {
            $hashLines.Add("$key : DRIFT current=$cur historical20261207=$expected")
        }
    } else {
        $hashLines.Add("$key : MISSING in current tree; historical20261207=$expected")
    }
}
Write-Utf8NoBom -Path (Join-Path $OutDir "00-toolbox-cases-hashes-$Stamp.txt") -Text ($hashLines -join "`r`n")

# toolbox/**/*.m total bytes (runbook section 1 item 7)
$toolboxDir = Join-Path $RepoRoot 'toolbox'
$mFiles = @(Get-ChildItem -LiteralPath $toolboxDir -Recurse -Filter '*.m' -ErrorAction SilentlyContinue)
$mBytes = ($mFiles | Measure-Object -Property Length -Sum).Sum
if (-not $mBytes) { $mBytes = 0 }
$tbLines = @(
    "toolbox/**/*.m snapshot",
    "generated=$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz')",
    "fileCount=$($mFiles.Count)",
    "totalBytes=$mBytes",
    "DISCIPLINE: toolbox .m files are hot-mounted; nobody may edit them during the run."
)
Write-Utf8NoBom -Path (Join-Path $OutDir "00-toolbox-mbytes-$Stamp.txt") -Text ($tbLines -join "`r`n")

# Pre-existing toolbox-report.md copy (runbook section 1 item 9: archive before rerun)
$preReport = Join-Path $RepoRoot 'docs\testing\toolbox-report.md'
if (Test-Path -LiteralPath $preReport) {
    Copy-Item -LiteralPath $preReport -Destination (Join-Path $OutDir "00-toolbox-report-preexisting-$Stamp.md")
}

Add-StepRecord -Seq '00' -Name 'snapshot-env-git-cases' -Status 'PASS' `
    -StdOutLog $snapPath `
    -Note "git=$([bool]$GitExe) cargo=$([bool]$CargoExe) node=$([bool]$NodeExe) matlab=$([bool]$MatlabExe) browser=$([bool]$Browser); caseJsonCount=$($caseFiles.Count); dirtyCount=$dirtyCount" | Out-Null

# ---------------------------------------------------------------------------
# Step 01: cargo fmt --all -- --check
# ---------------------------------------------------------------------------

Invoke-Captured -Seq '01' -Name 'cargo-fmt-check' -FilePath $CargoExe `
    -ArgLine 'fmt --all -- --check' `
    -OutLog (Join-Path $OutDir "01-fmt-$Stamp.out.log") `
    -ErrLog (Join-Path $OutDir "01-fmt-$Stamp.err.log") `
    -UnavailableStatus 'SKIP' `
    -UnavailableNote 'cargo not found; fmt check not executed' | Out-Null

# ---------------------------------------------------------------------------
# Step 02: cargo xtask layers
# ---------------------------------------------------------------------------

Invoke-Captured -Seq '02' -Name 'cargo-xtask-layers' -FilePath $CargoExe `
    -ArgLine 'xtask layers' `
    -OutLog (Join-Path $OutDir "02-layers-$Stamp.out.log") `
    -ErrLog (Join-Path $OutDir "02-layers-$Stamp.err.log") `
    -UnavailableStatus 'SKIP' `
    -UnavailableNote 'cargo not found; layer check not executed' | Out-Null

# ---------------------------------------------------------------------------
# Step 03: cargo test --workspace -j 1
# ---------------------------------------------------------------------------

Invoke-Captured -Seq '03' -Name 'cargo-test-workspace-j1' -FilePath $CargoExe `
    -ArgLine 'test --workspace -j 1' `
    -OutLog (Join-Path $OutDir "03-test-workspace-j1-$Stamp.out.log") `
    -ErrLog (Join-Path $OutDir "03-test-workspace-j1-$Stamp.err.log") `
    -UnavailableStatus 'SKIP' `
    -UnavailableNote 'cargo not found; workspace tests not executed' | Out-Null

# ---------------------------------------------------------------------------
# Step 04a: cargo build -p tl-cli (produces target\debug\tensorlab.exe)
# ---------------------------------------------------------------------------

$buildRec = Invoke-Captured -Seq '04a' -Name 'cargo-build-tl-cli' -FilePath $CargoExe `
    -ArgLine 'build -p tl-cli' `
    -OutLog (Join-Path $OutDir "04a-build-cli-$Stamp.out.log") `
    -ErrLog (Join-Path $OutDir "04a-build-cli-$Stamp.err.log") `
    -UnavailableStatus 'SKIP' `
    -UnavailableNote 'cargo not found; tl-cli build not executed'

# ---------------------------------------------------------------------------
# Step 04b: freeze the exe triple (SHA-256 / bytes / mtime) into artifacts
# ---------------------------------------------------------------------------

$FrozenExe = ''
$FreezeInfo = $null
$exePath = Join-Path $RepoRoot 'target\debug\tensorlab.exe'
$freezeLog = Join-Path $OutDir "04b-freeze-$Stamp.log"
$freezeJson = Join-Path $OutDir "exe-triple-$Stamp.json"
$freezeMd = Join-Path $OutDir "exe-ledger-row-fragment-$Stamp.md"

if ($buildRec.status -ne 'PASS' -or -not (Test-Path -LiteralPath $exePath)) {
    Add-StepRecord -Seq '04b' -Name 'freeze-exe-triple' -Status 'INCONCLUSIVE' `
        -StdOutLog $freezeLog -Note "build status=$($buildRec.status); exe exists=$(Test-Path -LiteralPath $exePath); cannot freeze a verified exe; compare/gates -Exe will not bind a SHA" | Out-Null
    Write-Utf8NoBom -Path $freezeLog -Text "freeze skipped/failed: build status=$($buildRec.status), exe=$exePath exists=$(Test-Path -LiteralPath $exePath)`r`n"
} else {
    $freezeOk = $false
    $freezeError = ''
    $stableItem = $null
    for ($attempt = 1; $attempt -le 6; $attempt++) {
        $i1 = Get-Item -LiteralPath $exePath
        $t1 = $i1.LastWriteTime
        $l1 = $i1.Length
        Start-Sleep -Seconds 10
        $i2 = Get-Item -LiteralPath $exePath
        if ($t1 -ne $i2.LastWriteTime -or $l1 -ne $i2.Length) {
            $freezeError = "attempt ${attempt}: mtime/length changed during the 10s stability sample"
            continue
        }
        try {
            $fs = [System.IO.File]::Open($exePath, 'Open', 'Read', 'Read')
            $fs.Close()
        } catch {
            $freezeError = "attempt ${attempt}: exclusive read open failed: $($_.Exception.Message)"
            continue
        }
        $stableItem = $i2
        $freezeOk = $true
        break
    }

    if (-not $freezeOk) {
        Add-StepRecord -Seq '04b' -Name 'freeze-exe-triple' -Status 'FAIL' `
            -StdOutLog $freezeLog -Note $freezeError | Out-Null
        Write-Utf8NoBom -Path $freezeLog -Text "freeze failed: $freezeError`r`n"
    } else {
        $sha = (Get-FileHash -LiteralPath $exePath -Algorithm SHA256).Hash
        $sha8 = $sha.Substring(0, 8).ToLower()
        $mtimeName = $stableItem.LastWriteTime.ToString('yyyyMMdd-HHmmss')
        $mtimeLocal = $stableItem.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss zzz')
        $bytes = $stableItem.Length
        $artDir = Join-Path $RepoRoot 'target\artifacts'
        New-Item -ItemType Directory -Force -Path $artDir | Out-Null
        $dst = Join-Path $artDir ("tensorlab-{0}-{1}.exe" -f $sha8, $mtimeName)
        $sameNameVerified = $false
        $copyAction = ''
        if (Test-Path -LiteralPath $dst) {
            $dstSha = (Get-FileHash -LiteralPath $dst -Algorithm SHA256).Hash
            if ($dstSha -ne $sha) {
                Add-StepRecord -Seq '04b' -Name 'freeze-exe-triple' -Status 'FAIL' `
                    -StdOutLog $freezeLog `
                    -Note "same-name artifact content mismatch (race must be exposed, not silently fixed): $dst" | Out-Null
                Write-Utf8NoBom -Path $freezeLog -Text "FATAL same-name artifact mismatch:`r`nsource=$exePath sha=$sha`r`nexisting=$dst sha=$dstSha`r`n"
                $freezeOk = $false
            } else {
                $sameNameVerified = $true
                $copyAction = 'existing artifact verified, not recopied'
            }
        } else {
            try {
                Copy-Item -LiteralPath $exePath -Destination $dst   # no -Force, per artifact-freeze.md
                $copyAction = 'copied (no -Force)'
            } catch {
                Add-StepRecord -Seq '04b' -Name 'freeze-exe-triple' -Status 'FAIL' `
                    -StdOutLog $freezeLog -Note "copy failed: $($_.Exception.Message)" | Out-Null
                $freezeOk = $false
            }
        }

        if ($freezeOk) {
            $FrozenExe = $dst
            $FreezeInfo = [pscustomobject][ordered]@{
                sourceExe        = $exePath
                sha256           = $sha
                sha8             = $sha8
                bytes            = $bytes
                mtimeLocal       = $mtimeLocal
                mtimeForFileName = $mtimeName
                frozenPath       = $dst
                sameNameVerified = $sameNameVerified
                copyAction       = $copyAction
                head             = $gitHead
                branch           = $gitBranch
                dirtyCount       = $dirtyCount
                builtBy          = 'Invoke-WindowsAcceptance.ps1 step 04a: cargo build -p tl-cli'
            }
            Write-Utf8NoBom -Path $freezeJson -Text ($FreezeInfo | ConvertTo-Json -Depth 4)

            # Ledger row fragment: 7 columns matching docs/testing/exe-ledger.md.
            # The script never appends to the ledger itself (append-only, human review).
            $frag = New-Object System.Collections.Generic.List[string]
            $frag.Add("<!--")
            $frag.Add("  Generated by Invoke-WindowsAcceptance.ps1 at $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz'), stamp=$Stamp.")
            $frag.Add("  NOT auto-appended. Review the tree-state cell, then append this single row")
            $frag.Add("  to the table in docs/testing/exe-ledger.md (append-only; do not overwrite rows).")
            $frag.Add("  gates.ps1 -Stage asserts matches column 1 (full 64-hex SHA).")
            $frag.Add("-->")
            $frag.Add("")
            $treeState = "HEAD=$gitHead branch=$gitBranch dirty=$dirtyCount; built during 2026-12-20 acceptance run; tree-state patch inventory NOT independently verified by collector"
            $frag.Add(("| ``{0}`` | {1:N0} | {2} | TODO-owner (acceptance collector build) | ``cargo build -p tl-cli`` (acceptance script step 04a) | {3} | ``{4}`` |" -f `
                $sha, $bytes, $mtimeLocal, $treeState, ($dst.Substring($RepoRoot.Length + 1))))
            Write-Utf8NoBom -Path $freezeMd -Text ($frag -join "`r`n")

            $logText = @(
                "freeze OK",
                "source=$exePath",
                "sha256=$sha",
                "bytes=$bytes",
                "mtime=$mtimeLocal",
                "frozen=$dst",
                "sameNameVerified=$sameNameVerified",
                "action=$copyAction",
                "ledger fragment (manual append): $freezeMd"
            )
            Write-Utf8NoBom -Path $freezeLog -Text (($logText -join "`r`n") + "`r`n")
            Add-StepRecord -Seq '04b' -Name 'freeze-exe-triple' -Status 'PASS' `
                -ExitCode '0' -StdOutLog $freezeJson -DurationSec 0 `
                -Note "frozen=$dst sha8=$sha8 bytes=$bytes; ledger row fragment written for manual review" | Out-Null
        }
    }
}

# ---------------------------------------------------------------------------
# Compare artifact collector (results.json / report / traces are overwritten
# by every runner run, so archive immediately after each step).
# ---------------------------------------------------------------------------

function Collect-CompareArtifacts {
    param([string]$SubDir)
    $dest = Join-Path $OutDir $SubDir
    New-Item -ItemType Directory -Force -Path $dest | Out-Null
    $tt = Join-Path $RepoRoot 'target\toolbox-tests'
    $manifest = New-Object System.Collections.Generic.List[string]
    $manifest.Add("compare artifact collection for $SubDir at $(Get-Date -Format 'o')")
    $manifest.Add("toolboxTestsDir=$tt")

    if (Test-Path -LiteralPath $tt) {
        $rj = Join-Path $tt 'results.json'
        if (Test-Path -LiteralPath $rj) {
            $ri = Get-Item -LiteralPath $rj
            $dst = Join-Path $dest "results-$Stamp.json"
            Copy-Item -LiteralPath $rj -Destination $dst
            $manifest.Add("results.json -> results-$Stamp.json (source mtime=$($ri.LastWriteTime.ToString('o')), bytes=$($ri.Length))")
        } else { $manifest.Add("results.json MISSING") }

        $rep = Join-Path $RepoRoot 'docs\testing\toolbox-report.md'
        if (Test-Path -LiteralPath $rep) {
            $ri = Get-Item -LiteralPath $rep
            Copy-Item -LiteralPath $rep -Destination (Join-Path $dest "toolbox-report-$Stamp.md")
            $manifest.Add("toolbox-report.md -> toolbox-report-$Stamp.md (source mtime=$($ri.LastWriteTime.ToString('o')))")
        } else { $manifest.Add("docs/testing/toolbox-report.md MISSING") }

        foreach ($pair in @(
            @{ Src = 'run-status.json'; Dst = "run-status-$Stamp.json" },
            @{ Src = 'FAILED.md'; Dst = "FAILED-$Stamp.md" }
        )) {
            $sp = Join-Path $tt $pair.Src
            if (Test-Path -LiteralPath $sp) {
                Copy-Item -LiteralPath $sp -Destination (Join-Path $dest $pair.Dst)
                $manifest.Add("$($pair.Src) -> $($pair.Dst)")
            } else {
                $manifest.Add("$($pair.Src) absent (normal when the run did not fail that way)")
            }
        }

        $newestLastRun = Get-ChildItem -LiteralPath $tt -Filter 'last-run-*.log' -ErrorAction SilentlyContinue |
            Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if ($newestLastRun) {
            Copy-Item -LiteralPath $newestLastRun.FullName -Destination (Join-Path $dest $newestLastRun.Name)
            $manifest.Add("newest last-run log: $($newestLastRun.Name) mtime=$($newestLastRun.LastWriteTime.ToString('o'))")
        }

        $newestTrace = Get-ChildItem -LiteralPath $tt -Filter 'run-trace-*.jsonl' -ErrorAction SilentlyContinue |
            Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if ($newestTrace) {
            Copy-Item -LiteralPath $newestTrace.FullName -Destination (Join-Path $dest $newestTrace.Name)
            $manifest.Add("newest trace jsonl: $($newestTrace.Name)")
        }
        $newestTraceFn = Get-ChildItem -LiteralPath $tt -Filter 'run-trace-functions-*.json' -ErrorAction SilentlyContinue |
            Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if ($newestTraceFn) {
            Copy-Item -LiteralPath $newestTraceFn.FullName -Destination (Join-Path $dest $newestTraceFn.Name)
            $manifest.Add("newest trace functions: $($newestTraceFn.Name)")
        }

        # Copy the newest timestamped tl-<stamp> script directory wholesale (small text).
        $newestTl = Get-ChildItem -LiteralPath $tt -Directory -Filter 'tl-*' -ErrorAction SilentlyContinue |
            Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if ($newestTl) {
            $tlDest = Join-Path $dest $newestTl.Name
            Copy-Item -LiteralPath $newestTl.FullName -Destination $tlDest -Recurse
            $cnt = @(Get-ChildItem -LiteralPath $newestTl.FullName -Recurse -File).Count
            $manifest.Add("newest tl script dir copied: $($newestTl.Name) files=$cnt")
        }

        $manifest.Add("")
        $manifest.Add("[all tl-* directories present at collection time]")
        foreach ($d in (Get-ChildItem -LiteralPath $tt -Directory -ErrorAction SilentlyContinue | Sort-Object Name)) {
            $cnt = @(Get-ChildItem -LiteralPath $d.FullName -Recurse -File -ErrorAction SilentlyContinue).Count
            $manifest.Add(("$($d.Name)`tmtime=$($d.LastWriteTime.ToString('o'))`tfiles=$cnt"))
        }
    } else {
        $manifest.Add("target\toolbox-tests does not exist; runner never produced artifacts.")
    }
    Write-Utf8NoBom -Path (Join-Path $dest "COLLECT-MANIFEST-$Stamp.txt") -Text (($manifest -join "`r`n") + "`r`n")
}

# ---------------------------------------------------------------------------
# Step 05: FULL toolbox compare with frozen exe + real MATLAB (runbook 2.2)
# ---------------------------------------------------------------------------

$compareCommonOk = $true
$compareBlockReason = ''
if (-not $NodeExe) {
    $compareCommonOk = $false
    $compareBlockReason = 'node not found; toolbox_compare.mjs cannot run (runbook 1.8: SKIP, never PASS)'
} elseif (-not $MatlabExe) {
    $compareCommonOk = $false
    $compareBlockReason = 'MATLAB R2026a win64 MATLAB.exe not found; same-caliber MATLAB compare is INCONCLUSIVE. The collector will NOT substitute --no-matlab (runbook 2.5).'
} elseif (-not $MatlabWin64Ok) {
    $compareCommonOk = $false
    $compareBlockReason = "Resolved MATLAB is not the required win64 path ('\bin\win64\MATLAB.exe'): $MatlabExe (runbook 1.4 rejects bin\matlab.exe in non-admin context)."
} elseif (-not $FrozenExe) {
    $compareCommonOk = $false
    $compareBlockReason = 'No frozen artifact exe; frozen rerun requires --tensorlab pointing at target\artifacts copy (runbook 2.1 / artifact-freeze section 1).'
}

if (-not $compareCommonOk) {
    Add-StepRecord -Seq '05' -Name 'compare-full-matlab-frozen' -Status 'INCONCLUSIVE' `
        -StdOutLog (Join-Path $OutDir "05-compare-full-$Stamp.out.log") `
        -StdErrLog (Join-Path $OutDir "05-compare-full-$Stamp.err.log") `
        -Note $compareBlockReason | Out-Null
    Add-StepRecord -Seq '06' -Name 'compare-lang-matlab-frozen' -Status 'INCONCLUSIVE' `
        -StdOutLog (Join-Path $OutDir "06-compare-lang-$Stamp.out.log") `
        -StdErrLog (Join-Path $OutDir "06-compare-lang-$Stamp.err.log") `
        -Note $compareBlockReason | Out-Null
} else {
    $mlArg = '"' + $MatlabExe + '"'
    $tlArg = '"' + $FrozenExe + '"'

    $argFull = "tests/toolbox_compare.mjs --tensorlab $tlArg --matlab $mlArg --timeout 60 --ml-chunk 200"
    Invoke-Captured -Seq '05' -Name 'compare-full-matlab-frozen' -FilePath $NodeExe `
        -ArgLine $argFull `
        -OutLog (Join-Path $OutDir "05-compare-full-$Stamp.out.log") `
        -ErrLog (Join-Path $OutDir "05-compare-full-$Stamp.err.log") `
        -UnavailableStatus 'INCONCLUSIVE' -UnavailableNote $compareBlockReason | Out-Null
    Collect-CompareArtifacts -SubDir "05-compare-full"

    # Step 06: --category lang (explicitly requested in the acceptance order).
    # Archive of the full run was collected above before this second runner starts,
    # because results.json / toolbox-report.md / tl\ are overwritten each run.
    $argLang = "tests/toolbox_compare.mjs --category lang --tensorlab $tlArg --matlab $mlArg --timeout 60 --ml-chunk 200"
    Invoke-Captured -Seq '06' -Name 'compare-lang-matlab-frozen' -FilePath $NodeExe `
        -ArgLine $argLang `
        -OutLog (Join-Path $OutDir "06-compare-lang-$Stamp.out.log") `
        -ErrLog (Join-Path $OutDir "06-compare-lang-$Stamp.err.log") `
        -UnavailableStatus 'INCONCLUSIVE' -UnavailableNote $compareBlockReason | Out-Null
    Collect-CompareArtifacts -SubDir "06-compare-lang"
}

# ---------------------------------------------------------------------------
# Step 07: GUI smoke (node apps/tl-desktop/ui/tests/gui_smoke.mjs)
# ---------------------------------------------------------------------------

$expectedVersion = ''
$cargoTomlPath = Join-Path $RepoRoot 'Cargo.toml'
try {
    $cargoTomlText = Get-Content -LiteralPath $cargoTomlPath -Raw
    $vm = [regex]::Match($cargoTomlText, '(?ms)^\[workspace\.package\]\s*$.*?^version\s*=\s*"([^"]+)"')
    if ($vm.Success) { $expectedVersion = $vm.Groups[1].Value }
} catch { $expectedVersion = '' }
if ($expectedVersion) { $env:TL_EXPECTED_VERSION = $expectedVersion }

$guiOut = Join-Path $OutDir "07-gui-smoke-$Stamp.out.log"
$guiErr = Join-Path $OutDir "07-gui-smoke-$Stamp.err.log"
if (-not $NodeExe) {
    Add-StepRecord -Seq '07' -Name 'gui-smoke' -Status 'SKIP' `
        -StdOutLog $guiOut -StdErrLog $guiErr -Note 'node not found; gui_smoke.mjs not executed' | Out-Null
} elseif (-not $expectedVersion) {
    Add-StepRecord -Seq '07' -Name 'gui-smoke' -Status 'INCONCLUSIVE' `
        -StdOutLog $guiOut -StdErrLog $guiErr `
        -Note 'Could not parse [workspace.package] version from root Cargo.toml; gui_smoke requires --expected-version and exits 1 when missing' | Out-Null
} else {
    $guiArg = "apps/tl-desktop/ui/tests/gui_smoke.mjs --expected-version $expectedVersion"
    if ($Browser) { $guiArg += " --browser `"$Browser`"" }
    $guiRec = Invoke-Captured -Seq '07' -Name 'gui-smoke' -FilePath $NodeExe `
        -ArgLine $guiArg -OutLog $guiOut -ErrLog $guiErr
    if (-not $Browser) {
        # The mjs prints "GUI SMOKE SKIPPED (treated as failure)" and exits 1 when
        # no browser can be resolved; classify the environment cause honestly.
        if ($guiRec.status -eq 'FAIL') {
            $guiRec.status = 'INCONCLUSIVE'
            $guiRec.note = 'No browser path resolved by collector; gui_smoke self-reports skip as failure. Install Edge/Chrome or pass -Browser.'
        }
    }
}

# ---------------------------------------------------------------------------
# Step 08: MATLAB rand 4 seeds x 624 words reference
# ---------------------------------------------------------------------------

$randOut = Join-Path $OutDir "08-rand-ref-matlab-$Stamp.out.log"
$randErr = Join-Path $OutDir "08-rand-ref-matlab-$Stamp.err.log"
$randScript = Join-Path $PSScriptRoot 'ml_rand_state_refs.m'

if (-not $MatlabExe) {
    Add-StepRecord -Seq '08' -Name 'rand-ref-4x624-matlab' -Status 'INCONCLUSIVE' `
        -StdOutLog $randOut -StdErrLog $randErr `
        -Note 'MATLAB R2026a not found; rand reference values cannot be generated (the TL rand-generator change needs ML-side anchors).' | Out-Null
} elseif (-not (Test-Path -LiteralPath $randScript)) {
    Add-StepRecord -Seq '08' -Name 'rand-ref-4x624-matlab' -Status 'FAIL' `
        -StdOutLog $randOut -StdErrLog $randErr `
        -Note "ml_rand_state_refs.m not found next to collector: $randScript" | Out-Null
} else {
    if (-not $MatlabRefDir) {
        if (Test-Path -LiteralPath 'F:\') {
            $MatlabRefDir = "F:\tl_tmp\tl_rand_ref\$Stamp"
        } else {
            $MatlabRefDir = "C:\tl_tmp\tl_rand_ref\$Stamp"
        }
    }
    New-Item -ItemType Directory -Force -Path $MatlabRefDir | Out-Null
    Copy-Item -LiteralPath $randScript -Destination (Join-Path $MatlabRefDir 'ml_rand_state_refs.m') -Force
    $env:TL_RAND_REF_OUT = $MatlabRefDir

    $randArg = "-sd `"$MatlabRefDir`" -batch ml_rand_state_refs"
    $randRec = Invoke-Captured -Seq '08' -Name 'rand-ref-4x624-matlab' -FilePath $MatlabExe `
        -ArgLine $randArg -OutLog $randOut -ErrLog $randErr `
        -UnavailableStatus 'INCONCLUSIVE' -UnavailableNote 'MATLAB unavailable'

    $randDest = Join-Path $OutDir '08-rand-ref'
    New-Item -ItemType Directory -Force -Path $randDest | Out-Null
    foreach ($pat in @('rand_states_4x624_*.json', 'rand_states_4x624_*.csv', 'rand_states_summary_*.txt')) {
        Get-ChildItem -LiteralPath $MatlabRefDir -Filter $pat -ErrorAction SilentlyContinue | ForEach-Object {
            Copy-Item -LiteralPath $_.FullName -Destination (Join-Path $randDest $_.Name)
        }
    }
    Copy-IfExists -Src $randOut -Dst (Join-Path $randDest (Split-Path -Leaf $randOut)) | Out-Null
    Copy-IfExists -Src $randErr -Dst (Join-Path $randDest (Split-Path -Leaf $randErr)) | Out-Null
    $produced = @(Get-ChildItem -LiteralPath $randDest -ErrorAction SilentlyContinue)
    if ($randRec.status -eq 'PASS' -and $produced.Count -eq 0) {
        $randRec.status = 'FAIL'
        $randRec.note = 'MATLAB exited 0 but no rand_states_* artifacts were collected; inspect the MATLAB logs.'
    }
}

# ---------------------------------------------------------------------------
# Step 09: section 9 literal item - gates.ps1 -Stage all (with -Exe frozen)
# ---------------------------------------------------------------------------

$gatesOut = Join-Path $OutDir "09-gates-all-console-$Stamp.out.log"
$gatesErr = Join-Path $OutDir "09-gates-all-console-$Stamp.err.log"
if ($SkipGatesAll) {
    Add-StepRecord -Seq '09' -Name 'gates-ps1-stage-all' -Status 'SKIP' `
        -StdOutLog $gatesOut -StdErrLog $gatesErr -Note 'Collector run with -SkipGatesAll; section 9 rerun intentionally skipped by operator.' | Out-Null
} else {
    $psExe = Join-Path $PSHOME 'powershell.exe'
    $gateScript = Join-Path $RepoRoot 'tools\gates.ps1'
    $gateArg = "-NoProfile -ExecutionPolicy Bypass -File `"$gateScript`" -Stage all"
    if ($FrozenExe) {
        $gateArg += " -Exe `"$FrozenExe`""
    }
    # If freeze is unavailable, intentionally run gates without -Exe: the asserts
    # stage records FAIL/INCONCLUSIVE itself. The collector never fakes an exe identity.
    if ($Browser) { $gateArg += " -Browser `"$Browser`"" }

    $gatesRec = Invoke-Captured -Seq '09' -Name 'gates-ps1-stage-all' -FilePath $psExe `
        -ArgLine $gateArg -OutLog $gatesOut -ErrLog $gatesErr -MapGateExit

    # gates.ps1 appends every run to docs\review\P0A-gates-raw.md (append mode).
    $p0a = Join-Path $RepoRoot 'docs\review\P0A-gates-raw.md'
    if (Test-Path -LiteralPath $p0a) {
        Copy-Item -LiteralPath $p0a -Destination (Join-Path $OutDir "09-P0A-gates-raw-copy-$Stamp.md")
    }
    # gates writes a temp log named p0a-gates-<childPid>.log under $env:TEMP.
    if ($gatesRec.processId) {
        $tmpGateLog = Join-Path $env:TEMP ("p0a-gates-{0}.log" -f $gatesRec.processId)
        if (Test-Path -LiteralPath $tmpGateLog) {
            Copy-Item -LiteralPath $tmpGateLog -Destination (Join-Path $OutDir "09-p0a-gates-temp-$Stamp.log")
        }
    }
}

# ---------------------------------------------------------------------------
# Summaries (CSV / JSON / Markdown) and return manifest
# ---------------------------------------------------------------------------

$summaryCsv = Join-Path $OutDir "STEP-SUMMARY-$Stamp.csv"
$script:Steps | Export-Csv -Path $summaryCsv -NoTypeInformation -Encoding UTF8

$summaryJson = Join-Path $OutDir "STEP-SUMMARY-$Stamp.json"
Write-Utf8NoBom -Path $summaryJson -Text (($script:Steps | ConvertTo-Json -Depth 5))

$md = New-Object System.Collections.Generic.List[string]
$md.Add("# Step summary - $Stamp")
$md.Add("")
$md.Add("repoRoot: ``$RepoRoot``  ")
$md.Add("host: ``$env:COMPUTERNAME``  user: ``$env:USERNAME``  ")
$md.Add("")
$md.Add("| seq | name | status | exit | durationSec | note |")
$md.Add("|---|---|---|---:|---:|---|")
foreach ($r in $script:Steps) {
    $note = [string]$r.note
    $note = $note -replace '\|', '/'
    $md.Add(("| {0} | {1} | **{2}** | {3} | {4} | {5} |" -f $r.seq, $r.name, $r.status, $r.exitCode, $r.durationSec, $note))
}
$failN = @($script:Steps | Where-Object { $_.status -eq 'FAIL' }).Count
$incN = @($script:Steps | Where-Object { $_.status -eq 'INCONCLUSIVE' }).Count
$skipN = @($script:Steps | Where-Object { $_.status -eq 'SKIP' }).Count
$passN = @($script:Steps | Where-Object { $_.status -eq 'PASS' }).Count
$overall = 'PASS'
if ($failN -gt 0) { $overall = 'FAIL' }
elseif ($incN -gt 0 -or $skipN -gt 0) { $overall = 'INCONCLUSIVE' }
$md.Add("")
$md.Add("Counts: PASS=$passN FAIL=$failN INCONCLUSIVE=$incN SKIP=$skipN")
$md.Add("")
$md.Add("Overall collector verdict (mechanical): **$overall**")
$md.Add("")
$md.Add("Reminder: SKIP = not tested, never PASS. INCONCLUSIVE means the raw evidence is missing or gates returned 3. The toolbox runner can return exit 0 even when all cases are SKIP/WARN/TIMEOUT; read the eight buckets in the archived toolbox report.")
Write-Utf8NoBom -Path (Join-Path $OutDir "STEP-SUMMARY-$Stamp.md") -Text (($md -join "`r`n") + "`r`n")

# Return manifest with hashes (the manifest file itself is written last).
$manifestLines = New-Object System.Collections.Generic.List[string]
$manifestLines.Add("RETURN MANIFEST - $Stamp")
$manifestLines.Add("generated=$(Get-Date -Format 'o')")
$manifestLines.Add("outDir=$OutDir")
$manifestLines.Add("overall=$overall PASS=$passN FAIL=$failN INC=$incN SKIP=$skipN")
$manifestLines.Add("")
$allFiles = Get-ChildItem -LiteralPath $OutDir -Recurse -File | Sort-Object FullName
foreach ($f in $allFiles) {
    $rel = $f.FullName.Substring($OutDir.Length + 1)
    $h = (Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash
    $manifestLines.Add(("{0,12}  {1}  {2}" -f $f.Length, $h, $rel))
}
Write-Utf8NoBom -Path (Join-Path $OutDir "RETURN-MANIFEST-$Stamp.txt") -Text (($manifestLines -join "`r`n") + "`r`n")

$zipPath = ''
if ($Zip) {
    $zipPath = Join-Path (Split-Path -Parent $OutDir) "tensorlab-acceptance-return-$env:COMPUTERNAME-$Stamp.zip"
    if (Test-Path -LiteralPath $zipPath) {
        $zipPath = Join-Path (Split-Path -Parent $OutDir) "tensorlab-acceptance-return-$env:COMPUTERNAME-$Stamp-$PID.zip"
    }
    Compress-Archive -Path (Join-Path $OutDir '*') -DestinationPath $zipPath -CompressionLevel Optimal
}

Write-Host ''
Write-Host '================================================================'
Write-Host " Acceptance collection finished. Overall (mechanical): $overall"
Write-Host " Return folder: $OutDir"
Write-Host " Summary: $(Join-Path $OutDir "STEP-SUMMARY-$Stamp.md")"
if ($zipPath) { Write-Host " Zip: $zipPath" }
else { Write-Host " No zip created; compress the folder manually or rerun with -Zip." }
Write-Host ' Next: fill RETURN-CHECKLIST template and upload the return folder/zip.'
Write-Host ' SKIP/INCONCLUSIVE are NOT PASS; inspect every FAIL before rerunning.'
Write-Host '================================================================'

param([switch]$Apply)
# Four-step landing for the lastwarn diagnostics stage (no build, no window).
#   1) write temp next to target      2) self-check (ABORT on mismatch)
#   3) refresh mtime                  4) rename over target
# Every guard is a hard assert; a failed guard removes its temp and ABORTS without touching the target.
$ErrorActionPreference = 'Stop'
$unit = 'F:\软件开发\TensorLab\docs\review\2026-12-11-l2-l7-lastwarn-wire'
$stage = Join-Path $unit 'patch\stage'
$dir  = 'F:\软件开发\TensorLab\third_party\runmat\runmat-runtime\src\builtins\diagnostics'
$repo = 'F:\软件开发\TensorLab'
$git  = 'C:\Users\admin\AppData\Local\TensorLab\tools\MinGit\cmd\git.exe'

$abort = $false
function Fail($msg) { Write-Output ("ABORT|" + $msg); $script:abort = $true }
function Triple($p) {
    if (-not (Test-Path $p)) { return 'ABSENT' }
    $b = [System.IO.File]::ReadAllBytes($p)
    $bom = ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF)
    $cr = 0; $lf = 0
    foreach ($x in $b) { if ($x -eq 13) { $cr++ }; if ($x -eq 10) { $lf++ } }
    $sha = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
    $mt = (Get-Item -LiteralPath $p).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss.fff')
    return ("BYTES={0}|LF={1}|CR={2}|BOM={3}|SHA={4}|MTIME={5}" -f $b.Length, $lf, $cr, $bom, $sha, $mt)
}

# ---- expected fingerprints (Leader 05:21 citation, independently re-measured 05:2x) ----
$EXP = @{
    'warning.rs' = @{ Bytes = 58968; Sha = '839135C528AE84AE6ECFBD968B086A10A609707996050221A3480B5E240A27C3' }
    'mod.rs'     = @{ Bytes = 212;   Sha = '5E2F0C1665E6694FE06F7910E252B799BD11ECC9F282CB03EA4CA6F36DA6B45C' }
    'lastwarn.rs'= @{ Bytes = 7670;  Sha = '1ACA293652D15F2E92AA1BEAB7C6F814EE99B349E6619C1375FF5BC34F27FB23' }
}
$PRE = @{
    'warning.rs' = @{ Bytes = 58181; Sha = '79FE7DBA28AA9A07495B8798A622253667DE96BFAB07BC063A423D00C46D0AD0' }
    'mod.rs'     = @{ Bytes = 194;   Sha = '29F394AF3EED77B151DADFD0AD458C4A04009D7B1EF1F3BDF802EFB6837FF234' }
}

Write-Output ('PHASE|' + $(if ($Apply) { 'APPLY' } else { 'DRYRUN' }))
Write-Output '--- 0. source-of-truth guards (stage fingerprints must equal the cited ones) ---'
foreach ($n in @('warning.rs', 'mod.rs', 'lastwarn.rs')) {
    $p = Join-Path $stage $n
    if (-not (Test-Path $p)) { Fail "stage_missing:$n"; continue }
    $b = [System.IO.File]::ReadAllBytes($p)
    $sha = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
    $ok = ($b.Length -eq $EXP[$n].Bytes -and $sha -eq $EXP[$n].Sha)
    Write-Output ("STAGE|{0}|{1}|MATCHES_EXPECTED={2}" -f $n, (Triple $p), $ok)
    if (-not $ok) { Fail "stage_fingerprint_drift:$n" }
}

Write-Output '--- 0b. original encoding facts (read, not assumed) ---'
foreach ($n in @('warning.rs', 'mod.rs')) {
    $p = Join-Path $dir $n
    $b = [System.IO.File]::ReadAllBytes($p)
    $sha = (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash
    $ok = ($b.Length -eq $PRE[$n].Bytes -and $sha -eq $PRE[$n].Sha)
    Write-Output ("PRE|{0}|{1}|MATCHES_EXPECTED={2}" -f $n, (Triple $p), $ok)
    if (-not $ok) { Fail "pre_fingerprint_drift:$n" }
}
$sb = [System.IO.File]::ReadAllBytes((Join-Path $stage 'warning.rs'))
$ob = [System.IO.File]::ReadAllBytes((Join-Path $dir 'warning.rs'))
$sBom = ($sb.Length -ge 3 -and $sb[0] -eq 0xEF -and $sb[1] -eq 0xBB -and $sb[2] -eq 0xBF)
$oBom = ($ob.Length -ge 3 -and $ob[0] -eq 0xEF -and $ob[1] -eq 0xBB -and $ob[2] -eq 0xBF)
$sCr = ([System.IO.File]::ReadAllBytes((Join-Path $stage 'warning.rs')) | Where-Object { $_ -eq 13 }).Count
$oCr = ([System.IO.File]::ReadAllBytes((Join-Path $dir 'warning.rs')) | Where-Object { $_ -eq 13 }).Count
Write-Output ("ENCODING|warning.rs|ORIG_BOM={0}|STAGE_BOM={1}|ORIG_CR={2}|STAGE_CR={3}" -f $oBom, $sBom, $oCr, $sCr)
if ($oBom -ne $sBom -or $oCr -ne $sCr) { Fail 'encoding_mismatch:warning.rs' }

if ($abort) { Write-Output 'LAND_VERDICT=ABORT (nothing written)'; exit 2 }

Write-Output '--- 1..4. temp -> self-check -> mtime -> rename ---'
foreach ($n in @('warning.rs', 'mod.rs', 'lastwarn.rs')) {
    $dst = Join-Path $dir $n
    $tmpf = Join-Path $dir ($n + '.g6tmp')
    $bytes = [System.IO.File]::ReadAllBytes((Join-Path $stage $n))
    if ($Apply) {
        [System.IO.File]::WriteAllBytes($tmpf, $bytes)
    }
    $tmpSha = if ($Apply) { (Get-FileHash -LiteralPath $tmpf -Algorithm SHA256).Hash } else { 'NOT_WRITTEN' }
    $tmpLen = if ($Apply) { (Get-Item -LiteralPath $tmpf).Length } else { -1 }
    $good = ($Apply -and $tmpLen -eq $EXP[$n].Bytes -and $tmpSha -eq $EXP[$n].Sha)
    Write-Output ("TEMP|{0}|BYTES={1}|SHA={2}|EQUALS_STAGE={3}" -f $n, $tmpLen, $tmpSha, $good)
    if ($Apply -and -not $good) {
        if (Test-Path $tmpf) { Remove-Item -LiteralPath $tmpf -Force }
        Fail "temp_selfcheck_failed:$n"
        continue
    }
    if ($Apply) {
        $now = Get-Date
        (Get-Item -LiteralPath $tmpf).LastWriteTime = $now
        Move-Item -LiteralPath $tmpf -Destination $dst -Force
        (Get-Item -LiteralPath $dst).LastWriteTime = $now
        Write-Output ("LANDED|{0}|{1}" -f $n, (Triple $dst))
    }
}

if ($abort) { Write-Output 'LAND_VERDICT=ABORT (targets untouched)'; exit 2 }
if (-not $Apply) { Write-Output 'DRYRUN_VERDICT=OK (guards passed, nothing written)'; exit 0 }

Write-Output '--- after: targets ---'
foreach ($n in @('warning.rs', 'mod.rs', 'lastwarn.rs')) { Write-Output ("POST|{0}|{1}" -f $n, (Triple (Join-Path $dir $n))) }

Write-Output '--- after: git footprint of diagnostics/ ---'
$st = & $git -c core.autocrlf=false -c core.safecrlf=false -C $repo status --porcelain -- 'third_party/runmat/runmat-runtime/src/builtins/diagnostics'
Write-Output ('GIT_STATUS_LINES=' + ($st | Measure-Object).Count)
$st | ForEach-Object { Write-Output ('GIT  ' + $_) }

Write-Output '--- after: no stray temp files ---'
$stray = Get-ChildItem -LiteralPath $dir -Filter '*.g6tmp' -ErrorAction SilentlyContinue
Write-Output ('STRAY_TMP=' + ($stray | Measure-Object).Count)
Write-Output 'LAND_VERDICT=OK'
exit 0

# Retest the 12 imaginary-juxtaposition grids against the MATLAB truth table.
#
# Rules this script obeys (Leader 06:20 ruling):
#   * NO expectation literals in this file. Expectations are read from
#     imag_juxt_12_expectations.tsv, whose header records the sha256 of the
#     truth markdown it was transcribed from. If that sha no longer matches the
#     file on disk, this script REFUSES to judge.
#   * Raw results (exit + stdout + stderr first line) are always dumped FIRST,
#     unconditionally, for all 12 grids; verdicts are computed only afterwards.
#   * Three denominators are reported separately:
#       should_fix 3/3  |  must_not_change 9/9  |  total 12/12
#   * Any grid that flips from "matches truth" to "does not match" is a failure,
#     not a rounding difference.
#
# Usage:
#   powershell -File verify_imag_juxt_12.ps1 [-Exe <path>] [-Tag <label>]
# ASCII only (PS 5.1 reads .ps1 as ANSI); CJK paths are derived, never stored.
param(
    [string]$Exe = '',
    [string]$Tag = '',
    [switch]$DryRun = $false
)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$proj = (Resolve-Path (Join-Path $here '..\..\..')).Path
$utf8 = New-Object System.Text.UTF8Encoding($false)
$truthMd = (Resolve-Path (Join-Path $here '..\2026-12-08-imag-juxt-truth-table.md')).Path
$expFile = Join-Path $here 'imag_juxt_12_expectations.tsv'

if ($Exe -eq '') { $Exe = Join-Path $proj 'target\debug\tensorlab.exe' }
if (-not (Test-Path $Exe)) { throw "exe not found: $Exe" }
$exeItem = Get-Item $Exe
$exeSha = (Get-FileHash -Algorithm SHA256 -Path $Exe).Hash
if ($Tag -eq '') { $Tag = $exeSha.Substring(0, 8) }

$expLines = [System.IO.File]::ReadAllLines($expFile)
$meta = @{}
$expRows = New-Object System.Collections.Generic.List[object]
foreach ($ln in $expLines) {
    if ($ln -like '#meta *') {
        $body = $ln.Substring(6)
        $eq = $body.IndexOf('=')
        if ($eq -gt 0) { $meta[$body.Substring(0, $eq)] = $body.Substring($eq + 1) }
        continue
    }
    # single-quoted strings do NOT expand `t, so build the tab explicitly
    if ($ln -like ('case' + [char]9 + '*')) { continue }
    if ($ln.Trim() -eq '') { continue }
    $f = $ln -split "`t"
    $expRows.Add([pscustomobject]@{ case = $f[0]; bucket = $f[1]; count = [int]$f[2]; joined = $f[3] })
}

# --- staleness gate: expectations must still be transcribed from the same truth doc ---
$actualMdSha = (Get-FileHash -Algorithm SHA256 -Path $truthMd).Hash
$recordedMdSha = ''
if ($meta.ContainsKey('truth_md_sha256')) { $recordedMdSha = $meta['truth_md_sha256'] }
'--- expectations provenance ---'
('truth_md=' + $truthMd)
('truth_md_sha256_recorded=' + $recordedMdSha)
('truth_md_sha256_actual=' + $actualMdSha)
('matlab_version=' + $meta['matlab_version'])
if ($recordedMdSha -ne $actualMdSha) {
    'STALE: truth_md_sha256 expected=' + $recordedMdSha + ' actual=' + $actualMdSha + ' => REFUSING TO JUDGE'
    'Why: the expectations TSV was transcribed from a different revision of the truth markdown.'
    'Fix: re-run gen_imag_juxt_expectations.ps1 to regenerate imag_juxt_12_expectations.tsv, then re-run this script.'
    exit 2
}

if ($DryRun) {
    '--- DRY RUN: provenance gate passed; NO exe executed, NO verdict computed ---'
    ('expectations_rows=' + $expRows.Count)
    foreach ($r in $expRows) { $r.case + '  [' + $r.bucket + ']  expected_lines=' + $r.count }
    exit 0
}

function Invoke-Case([string]$scriptPath) {    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $Exe
    $psi.Arguments = 'run "' + $scriptPath + '"'
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = $utf8
    $psi.StandardErrorEncoding = $utf8
    $psi.WorkingDirectory = $proj
    $p = [System.Diagnostics.Process]::Start($psi)
    $soTask = $p.StandardOutput.ReadToEndAsync()
    $seTask = $p.StandardError.ReadToEndAsync()
    $p.WaitForExit()
    return [pscustomobject]@{ code = [string]$p.ExitCode; so = $soTask.Result; se = $seTask.Result }
}

function NormalizeLine([string]$s) {
    return ($s -replace 're=-0\b', 're=0')
}

function HasNegZero([string]$s) {
    return ($s -match 're=-0\b')
}

# ---------- 1) unconditional raw dump for all 12 grids ----------
$rawRows = New-Object System.Collections.Generic.List[string]
$rawRows.Add('#meta dumped_at=' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
$rawRows.Add('#meta exe=' + $Exe)
$rawRows.Add('#meta exe_sha256=' + $exeSha)
$rawRows.Add('#meta exe_bytes=' + $exeItem.Length)
$rawRows.Add('#meta exe_mtime=' + $exeItem.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))
$rawRows.Add('#meta note=raw dump written BEFORE any verdict is computed')
$rawRows.Add('case	exit	stdout_line_count	stderr_first_line	stdout_joined')

$observed = @{}
foreach ($r in $expRows) {
    $scriptPath = Join-Path $here ($r.case + '.m')
    $res = Invoke-Case $scriptPath
    $lines = @($res.so -split "`r?`n" | Where-Object { $_ -ne '' })
    $seFirst = ''
    if ($res.se -ne '') { $seFirst = (($res.se -split "`r?`n")[0]).Trim() }
    $rawRows.Add($r.case + "`t" + $res.code + "`t" + $lines.Count + "`t" + $seFirst + "`t" + ($lines -join ' || '))
    $observed[$r.case] = [pscustomobject]@{ code = $res.code; lines = $lines }
}
$rawOut = Join-Path $here ('imag_juxt_12_raw_' + $Tag + '.tsv')
[System.IO.File]::WriteAllLines($rawOut, $rawRows, $utf8)
'--- raw dump (before judgement) ---'
$rawRows | ForEach-Object { $_ }

# ---------- 2) verdicts, computed only after the dump ----------
$fixPass = 0
$fixTotal = 0
$keepPass = 0
$keepTotal = 0
$verdictRows = New-Object System.Collections.Generic.List[string]
$verdictRows.Add('#meta judged_at=' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
$verdictRows.Add('#meta exe_sha256=' + $exeSha)
$verdictRows.Add('#meta signed_zero_rule=re=-0 is rewritten to re=0 ONLY on a line where BOTH sides carry re=-0; if only one side does, the grid FAILS without normalization')
$verdictRows.Add('case	bucket	verdict	first_diff	normalized_lines')

foreach ($r in $expRows) {
    $expArr = @($r.joined -split ' \|\| ')
    $obs = $observed[$r.case]
    $obsArr = @($obs.lines)
    $verdict = 'PASS'
    $diff = ''
    $normLog = ''
    if ($obs.code -ne '0') {
        $verdict = 'FAIL-EXIT'
        $diff = 'exit=' + $obs.code
    } elseif ($obsArr.Count -ne $expArr.Count) {
        $verdict = 'FAIL-LINECOUNT'
        $diff = 'lines expected=' + $expArr.Count + ' observed=' + $obsArr.Count
    } else {
        for ($i = 0; $i -lt $expArr.Count; $i++) {
            if ($expArr[$i] -eq $obsArr[$i]) { continue }
            # mismatch: the ONLY allowed forgiveness is signed-zero display, and
            # only when BOTH sides actually carry re=-0 on this very line.
            if ((HasNegZero $expArr[$i]) -and (HasNegZero $obsArr[$i]) -and ((NormalizeLine $expArr[$i]) -eq (NormalizeLine $obsArr[$i]))) {
                $normLog = $normLog + 'line' + ($i + 1) + ' expected=[' + $expArr[$i] + '] observed=[' + $obsArr[$i] + ']; '
                continue
            }
            $verdict = 'FAIL-STDOUT'
            $diff = 'line ' + ($i + 1) + ' expected=[' + $expArr[$i] + '] observed=[' + $obsArr[$i] + ']'
            break
        }
    }
    if ($r.bucket -eq 'should_fix') {
        $fixTotal++
        if ($verdict -eq 'PASS') { $fixPass++ }
    } else {
        $keepTotal++
        if ($verdict -eq 'PASS') { $keepPass++ }
    }
    $verdictRows.Add($r.case + "`t" + $r.bucket + "`t" + $verdict + "`t" + $diff + "`t" + $normLog)
    ($r.case + '  [' + $r.bucket + ']  ' + $verdict + '  ' + $diff)
    if ($normLog -ne '') { '   normalized (both sides had re=-0): ' + $normLog }
}

$verdictOut = Join-Path $here ('imag_juxt_12_verdict_' + $Tag + '.tsv')
[System.IO.File]::WriteAllLines($verdictOut, $verdictRows, $utf8)

$total = $fixTotal + $keepTotal
$normCount = ($verdictRows | Where-Object { $_ -notlike '#meta*' -and $_ -notlike ('case' + [char]9 + '*') -and ($_ -split "`t")[4] -ne '' }).Count
'--- denominators ---'
('should_fix ' + $fixPass + '/' + $fixTotal + '  |  must_not_change ' + $keepPass + '/' + $keepTotal + '  |  total ' + ($fixPass + $keepPass) + '/' + $total)
('signed_zero_normalized_grids=' + $normCount + '  (rule: only when BOTH sides carry re=-0; details in verdict tsv column normalized_lines)')
('exe_sha256=' + $exeSha)
('raw=' + $rawOut)
('verdict=' + $verdictOut)
if (($fixPass -eq $fixTotal) -and ($keepPass -eq $keepTotal)) {
    'RESULT=ALL-12-PASS'
    exit 0
}
'RESULT=FAIL (any flip from match to mismatch counts as failure; see verdict tsv first_diff column)'
exit 1

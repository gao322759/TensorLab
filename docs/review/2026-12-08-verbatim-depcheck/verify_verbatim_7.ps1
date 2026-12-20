# Exit-layer verdict for the multi-chunk fprintf grids (t1/t3/t4/t5/t6/t7/t8).
#
# Two criteria, BOTH required (Leader 06:55 GO):
#   (a) line count must drop from the pre-fix baseline to MATLAB's count
#   (b) stdout must be BYTE-EXACT vs MATLAB R2026a truth
# Line count matching while bytes differ is NOT a pass.
# t8_cell_imag is reported separately: line count only, content is still wrong
# (matrix-side -2i bias belongs to TL-L3-IMAG-JUXTAPOSITION, not this batch).
#
# Baseline source : ..\2026-12-08-imag-juxt-precheck\before_baseline_tl.tsv
#                   (exe 3EFAC5A2...FC366, PRE-FIX, captured 2026-12-08 06:16:21)
# Truth source    : ..\2026-12-08-imag-juxt-precheck\matlab_case_truth.out.txt
#                   (MATLAB R2026a 26.1.0.3203278, running the very same scripts)
# ASCII only (PS 5.1 reads .ps1 as ANSI).
param(
    [Parameter(Mandatory=$true)][string]$Exe,
    [Parameter(Mandatory=$true)][string]$ExpectSha256
)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$caseDir = (Resolve-Path (Join-Path $here '..\2026-12-08-cell-space-sep-precheck')).Path
$preDir = (Resolve-Path (Join-Path $here '..\2026-12-08-imag-juxt-precheck')).Path
$utf8 = New-Object System.Text.UTF8Encoding($false)
$exeItem = Get-Item -LiteralPath $Exe
$exeSha = (Get-FileHash -LiteralPath $Exe -Algorithm SHA256).Hash
if ($exeSha -ne $ExpectSha256.ToUpper()) {
    throw ('exe sha256 mismatch: expect=' + $ExpectSha256.ToUpper() + ' actual=' + $exeSha)
}

# ---- baseline (pre-fix line counts) ----
$baseLines = [System.IO.File]::ReadAllLines((Join-Path $preDir 'before_baseline_tl.tsv'))
$baseCount = @{}
foreach ($ln in $baseLines) {
    if ($ln -like '#meta*' -or $ln -like ('case' + [char]9 + '*') -or $ln.Trim() -eq '') { continue }
    $f = $ln -split "`t"
    $baseCount[$f[0]] = [int]$f[3]
}

# ---- MATLAB truth per case ----
$truthLines = [System.IO.File]::ReadAllLines((Join-Path $preDir 'matlab_case_truth.out.txt'))
$truth = @{}
$cur = $null
$acc = New-Object System.Collections.Generic.List[string]
foreach ($ln in $truthLines) {
    if ($ln -match '^@CASE\s+(\S+)\s*$') {
        if ($null -ne $cur) { $truth[$cur] = $acc.ToArray() }
        $cur = $Matches[1]
        $acc = New-Object System.Collections.Generic.List[string]
        continue
    }
    if ($ln -match '^@(DONE|MATLAB_VER|CASEDIR|ERR)\b') { continue }
    if ($null -ne $cur -and $ln -ne '') { $acc.Add($ln) }
}
if ($null -ne $cur) { $truth[$cur] = $acc.ToArray() }

function Invoke-Case([string]$name) {
    $file = Join-Path $caseDir ($name + '.m')
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $Exe
    $psi.Arguments = 'run "' + $file + '"'
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = $utf8
    $psi.StandardErrorEncoding = $utf8
    $psi.WorkingDirectory = (Resolve-Path (Join-Path $here '..\..\..')).Path
    $p = [System.Diagnostics.Process]::Start($psi)
    $soTask = $p.StandardOutput.ReadToEndAsync()
    $seTask = $p.StandardError.ReadToEndAsync()
    $p.WaitForExit()
    return [pscustomobject]@{ code = [string]$p.ExitCode; so = $soTask.Result; se = $seTask.Result }
}

$mainCases = @('t1_nospace','t3_bothspace','t4_mixed_len','t5_vars_frontsp','t6_vars_bothsp','t7_vars_nospace')
$t8Cases = @('t8_cell_imag')

$rows = New-Object System.Collections.Generic.List[string]
$rows.Add('#meta judged_at=' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
$rows.Add('#meta exe=' + $Exe)
$rows.Add('#meta exe_sha256=' + $exeSha)
$rows.Add('#meta exe_bytes=' + $exeItem.Length)
$rows.Add('#meta exe_mtime=' + $exeItem.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))
$rows.Add('#meta baseline=before_baseline_tl.tsv (exe 3EFAC5A2...FC366 PRE-FIX)')
$rows.Add('#meta truth=matlab_case_truth.out.txt (MATLAB R2026a 26.1.0.3203278)')
$rows.Add('#meta rule=line count must equal MATLAB count AND stdout must be byte-exact; t8 judged on line count only')
$rows.Add('case	before_lines	after_lines	matlab_lines	bytes_match	verdict	stdout_joined')

$allPass = $true
foreach ($n in ($mainCases + $t8Cases)) {
    $r = Invoke-Case $n
    $exp = $truth[$n]
    $expText = ($exp -join "`n") + "`n"
    $obsLines = @($r.so -split "`r?`n" | Where-Object { $_ -ne '' })
    $bytesMatch = ($r.so -eq $expText)
    $b = $baseCount[$n]
    $verdict = 'PASS'
    if ($n -eq 't8_cell_imag') {
        if ($obsLines.Count -ne $exp.Count) { $verdict = 'FAIL-LINECOUNT' }
        else { $verdict = 'LINECOUNT-OK-CONTENT-STILL-WRONG' }
        if ($obsLines.Count -ne $exp.Count) { $allPass = $false }
    } else {
        if ($obsLines.Count -ne $exp.Count) { $verdict = 'FAIL-LINECOUNT'; $allPass = $false }
        elseif (-not $bytesMatch) { $verdict = 'FAIL-BYTES'; $allPass = $false }
    }
    $soOne = ($obsLines -join ' || ')
    $rows.Add($n + "`t" + $b + "`t" + $obsLines.Count + "`t" + $exp.Count + "`t" + $bytesMatch + "`t" + $verdict + "`t" + $soOne)
    ($n + '  before=' + $b + ' -> after=' + $obsLines.Count + '  matlab=' + $exp.Count + '  bytes_match=' + $bytesMatch + '  ' + $verdict)
}

$out = Join-Path $here 'verbatim_depcheck_results.tsv'
[System.IO.File]::WriteAllLines($out, $rows, $utf8)
$rows | ForEach-Object { $_ }
('tsv=' + $out)
if ($allPass) { 'RESULT=ALL-LINE-COUNTS-OK (byte exact except t8 which is content-known-wrong)' } else { 'RESULT=FAIL' }
if ($allPass) { exit 0 } else { exit 1 }

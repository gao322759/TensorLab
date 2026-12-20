# 1) run the MATLAB truth driver once (single instance), capture stdout/stderr
# 2) capture the CURRENT (pre-fix) TL output for the same scripts as a "before"
#    baseline, so the record-only grids are not left with new values only.
# ASCII only (PS 5.1 reads .ps1 as ANSI); CJK paths are derived, never stored.
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$proj = (Resolve-Path (Join-Path $here '..\..\..')).Path
$caseDir = (Resolve-Path (Join-Path $here '..\2026-12-08-cell-space-sep-precheck')).Path
$matlab = 'D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe'
$exe = Join-Path $proj 'target\debug\tensorlab.exe'
$utf8 = New-Object System.Text.UTF8Encoding($false)

function Invoke-Capture([string]$fileName, [string]$args, [string]$workDir) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $fileName
    $psi.Arguments = $args
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = $utf8
    $psi.StandardErrorEncoding = $utf8
    $psi.WorkingDirectory = $workDir
    $p = [System.Diagnostics.Process]::Start($psi)
    $so = $p.StandardOutput.ReadToEnd()
    $se = $p.StandardError.ReadToEnd()
    $p.WaitForExit()
    return [pscustomobject]@{ code = $p.ExitCode; so = $so; se = $se }
}

# ---- 1) MATLAB truth ----
$driver = Join-Path $here 'matlab_case_truth_run.m'
$sw = [System.Diagnostics.Stopwatch]::StartNew()
$m = Invoke-Capture $matlab ('-batch "run(''' + $driver + ''')"') $here
$sw.Stop()
[System.IO.File]::WriteAllText((Join-Path $here 'matlab_case_truth.out.txt'), $m.so, $utf8)
[System.IO.File]::WriteAllText((Join-Path $here 'matlab_case_truth.err.txt'), $m.se, $utf8)
'--- matlab ---'
('exit=' + $m.code + ' elapsed_s=' + [math]::Round($sw.Elapsed.TotalSeconds, 1) + ' out_bytes=' + $m.so.Length + ' err_bytes=' + $m.se.Length)

# ---- 2) TL before baseline ----
$cases = @('t1_nospace','t3_bothspace','t4_mixed_len','t5_vars_frontsp','t6_vars_bothsp','t7_vars_nospace','t8_cell_imag')
$sha = (Get-FileHash -Algorithm SHA256 -Path $exe).Hash
$len = (Get-Item $exe).Length
$mtime = (Get-Item $exe).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')
$rows = New-Object System.Collections.Generic.List[string]
$rows.Add('#meta exe=' + $exe)
$rows.Add('#meta exe_sha256=' + $sha)
$rows.Add('#meta exe_bytes=' + $len)
$rows.Add('#meta exe_mtime=' + $mtime)
$rows.Add('#meta note=pre-fix baseline: per-entry newline padding still active in tl-cli print_report and tl-types console_text')
$rows.Add('case	group	exit	stdout_lines	record_only_before')
$groups = @{ 't1_nospace'='accept-judged'; 't3_bothspace'='accept-judged'; 't4_mixed_len'='accept-judged'; 't5_vars_frontsp'='accept-judged'; 't6_vars_bothsp'='not-in-denominator'; 't7_vars_nospace'='not-in-denominator'; 't8_cell_imag'='r7-record-only' }
foreach ($c in $cases) {
    $file = Join-Path $caseDir ($c + '.m')
    $r = Invoke-Capture $exe ('run "' + $file + '"') $proj
    $lines = @($r.so -split "`r?`n" | Where-Object { $_ -ne '' })
    $rows.Add($c + "`t" + $groups[$c] + "`t" + $r.code + "`t" + $lines.Count + "`t" + ($lines -join ' || '))
}
[System.IO.File]::WriteAllLines((Join-Path $here 'before_baseline_tl.tsv'), $rows, $utf8)
'--- tl before baseline ---'
('exe_sha256=' + $sha)
('exe_bytes=' + $len)
('exe_mtime=' + $mtime)
('tsv=' + (Join-Path $here 'before_baseline_tl.tsv'))
exit 0

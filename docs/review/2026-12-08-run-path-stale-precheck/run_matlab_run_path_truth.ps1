# MATLAB R2026a truth for TL-L5-RUN-PATH-STALE-SLOT: one MATLAB invocation per
# scenario (real exit code + real stderr text), strictly sequential, each capped.
# ASCII only (PS 5.1 reads .ps1 as ANSI); CJK paths are derived, never stored.
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$matlab = 'D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe'
$utf8 = New-Object System.Text.UTF8Encoding($false)
if (-not (Test-Path $matlab)) { throw "matlab not found: $matlab" }

$cases = @(
    's1_assign_then_fail',
    's2_multi_assign_then_fail',
    's3_semicolon_then_fail',
    's4_all_success'
)

$rows = New-Object System.Collections.Generic.List[string]
$rows.Add('#meta captured_at=' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
$rows.Add('#meta matlab=' + $matlab)
$rows.Add('#meta note=one MATLAB invocation per scenario; cap 300 s each; sequential (single instance)')
$rows.Add('case	exit	stdout_lines	stdout_joined	stderr_joined')

foreach ($c in $cases) {
    $script = Join-Path $here ($c + '.m')
    $outFile = Join-Path $here ($c + '.out.txt')
    $errFile = Join-Path $here ($c + '.err.txt')
    if (Test-Path $outFile) { Remove-Item $outFile -Force }
    if (Test-Path $errFile) { Remove-Item $errFile -Force }
    $argLine = '-batch "run(''' + $script + ''')"'
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $p = Start-Process -FilePath $matlab -ArgumentList $argLine -WorkingDirectory $here -NoNewWindow -PassThru -RedirectStandardOutput $outFile -RedirectStandardError $errFile
    $finished = $p.WaitForExit(300000)
    $sw.Stop()
    $code = 'KILLED_CAP'
    if ($finished) { $code = [string]$p.ExitCode }
    $so = ''
    $se = ''
    if (Test-Path $outFile) { $so = [System.IO.File]::ReadAllText($outFile) }
    if (Test-Path $errFile) { $se = [System.IO.File]::ReadAllText($errFile) }
    $lines = @($so -split "`r?`n" | Where-Object { $_ -ne '' })
    $seLines = @($se -split "`r?`n" | Where-Object { $_ -ne '' })
    $rows.Add($c + "`t" + $code + "`t" + $lines.Count + "`t" + ($lines -join ' || ') + "`t" + ($seLines -join ' || '))
    '--- ' + $c + ' exit=' + $code + ' elapsed_s=' + [math]::Round($sw.Elapsed.TotalSeconds, 1)
}

$out = Join-Path $here 'matlab_run_path_truth.tsv'
[System.IO.File]::WriteAllLines($out, $rows, $utf8)
'--- truth ---'
$rows | ForEach-Object { $_ }
('tsv=' + $out)

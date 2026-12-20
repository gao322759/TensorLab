# MATLAB R2026a truth, v2. One MATLAB invocation per scenario, strictly
# sequential, cap 300 s each. Uses System.Diagnostics.Process (NOT
# Start-Process -PassThru, whose ExitCode comes back empty on this box) so the
# exit code is real. Family A = `y = error(...)` (assignment to error output),
# Family B = bare `error(...)` statement (the MATLAB-legal way to abort a script).
# ASCII only (PS 5.1 reads .ps1 as ANSI); CJK paths are derived, never stored.
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$matlab = 'D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe'
$utf8 = New-Object System.Text.UTF8Encoding($false)
if (-not (Test-Path $matlab)) { throw "matlab not found: $matlab" }

function Invoke-Matlab([string]$scriptPath) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $matlab
    $psi.Arguments = "-batch `"run('" + $scriptPath + "')`""
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.StandardOutputEncoding = $utf8
    $psi.StandardErrorEncoding = $utf8
    $psi.WorkingDirectory = $here
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $p = [System.Diagnostics.Process]::Start($psi)
    $soTask = $p.StandardOutput.ReadToEndAsync()
    $seTask = $p.StandardError.ReadToEndAsync()
    $finished = $p.WaitForExit(300000)
    $sw.Stop()
    if (-not $finished) { try { $p.Kill() } catch { } }
    $code = 'KILLED_CAP'
    if ($finished) { $code = [string]$p.ExitCode }
    $so = ''
    $se = ''
    if ($finished) { $so = $soTask.Result; $se = $seTask.Result }
    return [pscustomobject]@{ code = $code; so = $so; se = $se; secs = [math]::Round($sw.Elapsed.TotalSeconds, 1) }
}

$cases = @(
    @{ name = 's1_assign_then_fail';           family = 'A-assign-error-output'; group = 'single_assign_then_fail' },
    @{ name = 's2_multi_assign_then_fail';     family = 'A-assign-error-output'; group = 'multi_assign_then_fail' },
    @{ name = 's3_semicolon_then_fail';        family = 'A-assign-error-output'; group = 'semicolon_then_fail' },
    @{ name = 's4_all_success';                family = 'A/B-shared';             group = 'all_success_regression' },
    @{ name = 't1_assign_then_bare_error';     family = 'B-bare-error-statement'; group = 'single_assign_then_fail' },
    @{ name = 't2_multi_assign_then_bare_error'; family = 'B-bare-error-statement'; group = 'multi_assign_then_fail' },
    @{ name = 't3_semicolon_then_bare_error';  family = 'B-bare-error-statement'; group = 'semicolon_then_fail' }
)

$rows = New-Object System.Collections.Generic.List[string]
$rows.Add('#meta captured_at=' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
$rows.Add('#meta matlab=' + $matlab)
$rows.Add('#meta note=one MATLAB invocation per scenario; cap 300 s; sequential (single instance); exit code from System.Diagnostics.Process.ExitCode')
$rows.Add('#meta note_family_A=assignment to error output: MATLAB R2026a raises TooManyOutputs, so family A is NOT a legal abort scenario (recorded for honesty)')
$rows.Add('#meta note_family_B=bare error statement: the MATLAB-legal abort scenario; use family B as the expected-value source')
$rows.Add('case	family	group	exit	elapsed_s	stdout_lines	stdout_joined	stderr_joined')

foreach ($c in $cases) {
    $script = Join-Path $here ($c.name + '.m')
    $r = Invoke-Matlab $script
    [System.IO.File]::WriteAllText((Join-Path $here ($c.name + '.out.txt')), $r.so, $utf8)
    [System.IO.File]::WriteAllText((Join-Path $here ($c.name + '.err.txt')), $r.se, $utf8)
    $lines = @($r.so -split "`r?`n" | Where-Object { $_ -ne '' })
    $seLines = @($r.se -split "`r?`n" | Where-Object { $_ -ne '' })
    $rows.Add($c.name + "`t" + $c.family + "`t" + $c.group + "`t" + $r.code + "`t" + $r.secs + "`t" + $lines.Count + "`t" + ($lines -join ' || ') + "`t" + ($seLines -join ' || '))
    '--- ' + $c.name + ' exit=' + $r.code + ' elapsed_s=' + $r.secs
}

$out = Join-Path $here 'matlab_run_path_truth.tsv'
[System.IO.File]::WriteAllLines($out, $rows, $utf8)
'--- truth v2 ---'
$rows | ForEach-Object { $_ }
('tsv=' + $out)

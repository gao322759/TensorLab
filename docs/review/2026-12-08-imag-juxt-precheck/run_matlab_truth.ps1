# Run the MATLAB truth driver once (single instance) and capture stdout/stderr.
# ASCII only (PS 5.1 reads .ps1 as ANSI). Path with CJK chars is derived from
# $PSScriptRoot so nothing non-ASCII is stored in this file.
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$driver = Join-Path $here 'matlab_imag_juxt_truth_run.m'
$matlab = 'D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe'
$outFile = Join-Path $here 'matlab_imag_juxt.out.txt'
$errFile = Join-Path $here 'matlab_imag_juxt.err.txt'
$utf8 = New-Object System.Text.UTF8Encoding($false)

if (-not (Test-Path $driver)) { throw "driver not found: $driver" }
if (-not (Test-Path $matlab)) { throw "matlab not found: $matlab" }

$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = $matlab
$psi.Arguments = '-batch "run(''' + $driver + ''')"'
$psi.UseShellExecute = $false
$psi.RedirectStandardOutput = $true
$psi.RedirectStandardError = $true
$psi.WorkingDirectory = $here

$sw = [System.Diagnostics.Stopwatch]::StartNew()
$proc = [System.Diagnostics.Process]::Start($psi)
$so = $proc.StandardOutput.ReadToEnd()
$se = $proc.StandardError.ReadToEnd()
$proc.WaitForExit()
$sw.Stop()

[System.IO.File]::WriteAllText($outFile, $so, $utf8)
[System.IO.File]::WriteAllText($errFile, $se, $utf8)

'--- summary ---'
('exit=' + $proc.ExitCode)
('elapsed_s=' + [math]::Round($sw.Elapsed.TotalSeconds, 1))
('stdout_bytes=' + $so.Length)
('stderr_bytes=' + $se.Length)
('out=' + $outFile)
('err=' + $errFile)
exit $proc.ExitCode

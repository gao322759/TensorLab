# Generic capped MATLAB runner: redirects to files so we can see how far it got
# even if it has to be killed. ASCII only (PS 5.1 reads .ps1 as ANSI).
# Usage: powershell -File run_matlab_capped.ps1 -Script <abs .m path> -Tag <out tag> [-CapSeconds 240]
param(
    [Parameter(Mandatory=$true)][string]$Script,
    [Parameter(Mandatory=$true)][string]$Tag,
    [int]$CapSeconds = 240
)
$ErrorActionPreference = 'Stop'
$matlab = 'D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe'
$outFile = Join-Path $PSScriptRoot ($Tag + '.out.txt')
$errFile = Join-Path $PSScriptRoot ($Tag + '.err.txt')
if (-not (Test-Path $Script)) { throw "script not found: $Script" }
if (Test-Path $outFile) { Remove-Item $outFile -Force }
if (Test-Path $errFile) { Remove-Item $errFile -Force }

$argLine = '-batch "run(''' + $Script + ''')"'
$sw = [System.Diagnostics.Stopwatch]::StartNew()
$p = Start-Process -FilePath $matlab -ArgumentList $argLine -WorkingDirectory $PSScriptRoot -NoNewWindow -PassThru -RedirectStandardOutput $outFile -RedirectStandardError $errFile
$finished = $p.WaitForExit($CapSeconds * 1000)
$sw.Stop()
if (-not $finished) {
    try { $p.Kill() } catch { }
    'STATUS=KILLED_CAP'
} else {
    'STATUS=EXITED'
}
('cap_seconds=' + $CapSeconds)
('elapsed_s=' + [math]::Round($sw.Elapsed.TotalSeconds, 1))
('out=' + $outFile)
$outLen = -1
if (Test-Path $outFile) { $outLen = (Get-Item $outFile).Length }
('out_bytes=' + $outLen)
('err=' + $errFile)
$errLen = -1
if (Test-Path $errFile) { $errLen = (Get-Item $errFile).Length }
('err_bytes=' + $errLen)

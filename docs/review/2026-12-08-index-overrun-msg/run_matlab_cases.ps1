# Run one MATLAB R2026a -batch per case file, byte-level capture (raw redirect,
# no console transcription), record exit code + sha256 + hex head.
# ASCII only (PS 5.1 reads .ps1 as ANSI). One instance at a time, serial.
# NOTE: PS 5.1 forbids if/else as an inline expression inside a parenthesised
# subexpression, so sizes are computed into variables first.
param(
    [Parameter(Mandatory=$true)][string]$Cases,
    [int]$CapSeconds = 180
)
$ErrorActionPreference = 'Stop'
$caseList = $Cases -split ','
$matlab = 'D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe'
if (-not (Test-Path $matlab)) { throw ('matlab not found: ' + $matlab) }
$here = $PSScriptRoot
$rows = New-Object System.Collections.Generic.List[string]
foreach ($c in $caseList) {
    $c = $c.Trim()
    if ($c -eq '') { continue }
    $script = Join-Path $here ($c + '.m')
    if (-not (Test-Path $script)) { throw ('case not found: ' + $script) }
    $outFile = Join-Path $here ('MATLAB_' + $c + '.stdout.bin')
    $errFile = Join-Path $here ('MATLAB_' + $c + '.stderr.bin')
    if (Test-Path $outFile) { Remove-Item $outFile -Force }
    if (Test-Path $errFile) { Remove-Item $errFile -Force }
    $argLine = '-batch "run(''' + $script + ''')"'
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $p = Start-Process -FilePath $matlab -ArgumentList $argLine -WorkingDirectory $here -NoNewWindow -PassThru -RedirectStandardOutput $outFile -RedirectStandardError $errFile
    $ok = $p.WaitForExit($CapSeconds * 1000)
    $sw.Stop()
    $ec = 'CAP'
    if ($ok) {
        try { $p.Refresh(); $ec = [string]$p.ExitCode } catch { $ec = 'NA' }
    } else {
        try { $p.Kill() } catch { }
    }
    $outLen = 0
    $errLen = 0
    $osha = ''
    $esha = ''
    $eb = @()
    if (Test-Path $outFile) { $outLen = (Get-Item $outFile).Length; $osha = (Get-FileHash -LiteralPath $outFile -Algorithm SHA256).Hash }
    if (Test-Path $errFile) { $errLen = (Get-Item $errFile).Length; $esha = (Get-FileHash -LiteralPath $errFile -Algorithm SHA256).Hash; $eb = [System.IO.File]::ReadAllBytes($errFile) }
    $head = ''
    $n = [math]::Min(48, $eb.Count)
    for ($i = 0; $i -lt $n; $i++) { $head += ('{0:X2}' -f $eb[$i]) }
    $rows.Add($c + "`t" + $ec + "`t" + $sw.Elapsed.TotalSeconds.ToString('0.0') + "`t" + $outLen + "`t" + $errLen + "`t" + $osha + "`t" + $esha + "`t" + $head)
    ($c + '  exit=' + $ec + '  ' + $sw.Elapsed.TotalSeconds.ToString('0.0') + 's  out_bytes=' + $outLen + '  err_bytes=' + $errLen)
    ('   stderr_hex_head=' + $head)
}
('--- rows (tab separated) ---')
$rows | ForEach-Object { $_ }

# Run one MATLAB R2026a -batch per case file; capture stdout/stderr bytes AND exit code
# (PSI via [System.Diagnostics.Process]::Start + BaseStream copies; Start-Process -PassThru
# returns an empty ExitCode, that defect is why this script exists).
# ASCII only (PS 5.1 reads .ps1 as ANSI). One MATLAB instance at a time, serial.
param(
    [Parameter(Mandatory=$true)][string]$Cases,
    [int]$CapSeconds = 180,
    [string]$TsvName = 'matlab_truth_debug_leak.tsv'
)
$ErrorActionPreference = 'Stop'
$matlab = 'D:\Program Files\MATLAB\R2026a\bin\win64\MATLAB.exe'
if (-not (Test-Path $matlab)) { throw ('matlab not found: ' + $matlab) }
$here = $PSScriptRoot
$utf8 = New-Object System.Text.UTF8Encoding($false)
$rows = New-Object System.Collections.Generic.List[string]
$rows.Add('#meta captured_at=' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
$rows.Add('#meta matlab=' + $matlab)
$rows.Add('case' + "`t" + 'exit' + "`t" + 'stdout_bytes' + "`t" + 'stderr_bytes' + "`t" + 'stdout_sha256' + "`t" + 'stderr_sha256')

foreach ($c in ($Cases -split ',')) {
    $c = $c.Trim()
    if ($c -eq '') { continue }
    $script = Join-Path $here ($c + '.m')
    if (-not (Test-Path $script)) { throw ('case not found: ' + $script) }
    $outFile = Join-Path $here ('MATLAB_' + $c + '.stdout.bin')
    $errFile = Join-Path $here ('MATLAB_' + $c + '.stderr.bin')

    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $matlab
    $psi.Arguments = '-batch "run(''' + $script + ''')"'
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.WorkingDirectory = $here
    $p = [System.Diagnostics.Process]::Start($psi)
    $oMs = New-Object System.IO.MemoryStream
    $eMs = New-Object System.IO.MemoryStream
    $ot = $p.StandardOutput.BaseStream.CopyToAsync($oMs)
    $et = $p.StandardError.BaseStream.CopyToAsync($eMs)
    $done = $p.WaitForExit($CapSeconds * 1000)
    if (-not $done) {
        try { $p.Kill() } catch { }
        ('STATUS=KILLED_CAP case=' + $c)
        continue
    }
    [System.Threading.Tasks.Task]::WaitAll(@($ot, $et))
    $ob = $oMs.ToArray()
    $eb = $eMs.ToArray()
    [System.IO.File]::WriteAllBytes($outFile, $ob)
    [System.IO.File]::WriteAllBytes($errFile, $eb)
    $osha = (Get-FileHash -LiteralPath $outFile -Algorithm SHA256).Hash
    $esha = (Get-FileHash -LiteralPath $errFile -Algorithm SHA256).Hash
    $rows.Add($c + "`t" + $p.ExitCode + "`t" + $ob.Length + "`t" + $eb.Length + "`t" + $osha + "`t" + $esha)

    ($c + '  exit=' + $p.ExitCode + '  stdout=' + $ob.Length + 'B  stderr=' + $eb.Length + 'B')
    ('   stdout_hex=' + (($ob | ForEach-Object { '{0:X2}' -f $_ }) -join ''))
    ('   stdout_text=' + (([System.Text.Encoding]::UTF8.GetString($ob)) -replace "`r",'<CR>' -replace "`n",'<LF>'))
    ('   stderr_text=' + (([System.Text.Encoding]::UTF8.GetString($eb)) -replace "`r",'<CR>' -replace "`n",'<LF>'))
}
('--- rows ---')
$rows | ForEach-Object { $_ }
[System.IO.File]::WriteAllLines((Join-Path $here $TsvName), $rows, $utf8)

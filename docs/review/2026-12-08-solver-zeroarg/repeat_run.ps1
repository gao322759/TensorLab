# Repeat the same case N times on the same exe; record exit code, stdout bytes, sha256, vm ms.
# ASCII only (PS 5.1 reads .ps1 as ANSI).
param(
    [Parameter(Mandatory=$true)][string]$Exe,
    [Parameter(Mandatory=$true)][string]$CasePath,
    [Parameter(Mandatory=$true)][string]$Tag,
    [int]$Times = 5,
    [string]$WorkDir = '',
    [int]$TimeoutMs = 0
)
$ErrorActionPreference = 'Stop'
if ($TimeoutMs -gt 0) { $env:TENSORLAB_RUN_TIMEOUT_MS = [string]$TimeoutMs }
$here = $PSScriptRoot
$utf8 = New-Object System.Text.UTF8Encoding($false)
if ([string]::IsNullOrWhiteSpace($WorkDir)) { $WorkDir = $here }
$exeSha = (Get-FileHash -LiteralPath $Exe -Algorithm SHA256).Hash
$rows = New-Object System.Collections.Generic.List[string]
$rows.Add('#meta captured_at=' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
$rows.Add('#meta exe=' + $Exe)
$rows.Add('#meta exe_sha256=' + $exeSha)
$rows.Add('#meta case=' + $CasePath)
$rows.Add('#meta workdir=' + $WorkDir)
$rows.Add('run' + "`t" + 'exit' + "`t" + 'stdout_bytes' + "`t" + 'stdout_sha256' + "`t" + 'stderr_first_line' + "`t" + 'stdout_text')
for ($i = 1; $i -le $Times; $i++) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $Exe
    $psi.Arguments = 'run "' + $CasePath + '"'
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.WorkingDirectory = $WorkDir
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $p = [System.Diagnostics.Process]::Start($psi)
    $outMs = New-Object System.IO.MemoryStream
    $errMs = New-Object System.IO.MemoryStream
    $ot = $p.StandardOutput.BaseStream.CopyToAsync($outMs)
    $et = $p.StandardError.BaseStream.CopyToAsync($errMs)
    [System.Threading.Tasks.Task]::WaitAll(@($ot, $et))
    $p.WaitForExit()
    $sw.Stop()
    $ob = $outMs.ToArray()
    $eb = $errMs.ToArray()
    $outFile = Join-Path $here ('TL_' + $Tag + '_run' + $i + '.stdout.bin')
    $errFile = Join-Path $here ('TL_' + $Tag + '_run' + $i + '.stderr.bin')
    [System.IO.File]::WriteAllBytes($outFile, $ob)
    [System.IO.File]::WriteAllBytes($errFile, $eb)
    $osha = (Get-FileHash -LiteralPath $outFile -Algorithm SHA256).Hash
    $outText = ([System.Text.Encoding]::UTF8.GetString($ob)) -replace "`r", '<CR>' -replace "`n", '<LF>'
    $errText = ([System.Text.Encoding]::UTF8.GetString($eb)) -replace "`r", '<CR>' -replace "`n", '<LF>'
    $rows.Add([string]$i + "`t" + $p.ExitCode + "`t" + $ob.Length + "`t" + $osha + "`t" + $errText + "`t" + $outText)
    ('run=' + $i + '  exit=' + $p.ExitCode + '  ms=' + $sw.ElapsedMilliseconds + '  stdout=' + $ob.Length + 'B  ' + $outText)
}
$rows | ForEach-Object { $_ }
[System.IO.File]::WriteAllLines((Join-Path $here ('repeat_' + $Tag + '.tsv')), $rows, $utf8)

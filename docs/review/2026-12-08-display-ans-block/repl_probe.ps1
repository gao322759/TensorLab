# REPL echo probe: feed fixed stdin lines to tensorlab.exe (no args) and capture raw bytes.
# ASCII only (PS 5.1 reads .ps1 as ANSI).
param(
    [Parameter(Mandatory=$true)][string]$Exe,
    [Parameter(Mandatory=$true)][string]$ExpectSha256,
    [Parameter(Mandatory=$true)][string]$Tag,
    [int]$CapSeconds = 60
)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$exeSha = (Get-FileHash -LiteralPath $Exe -Algorithm SHA256).Hash
if ($exeSha -ne $ExpectSha256.ToUpper()) { throw ('exe sha256 mismatch: expect=' + $ExpectSha256.ToUpper() + ' actual=' + $exeSha) }
$lines = @(
    '2',
    'A = [1 2; 3 4];',
    'A',
    'v = 7;',
    'v',
    '[1 2 3]',
    'disp(2)',
    '5;',
    'exit'
)
$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = $Exe
$psi.Arguments = ''
$psi.UseShellExecute = $false
$psi.RedirectStandardInput = $true
$psi.RedirectStandardOutput = $true
$psi.RedirectStandardError = $true
$psi.WorkingDirectory = $here
$p = [System.Diagnostics.Process]::Start($psi)
$oMs = New-Object System.IO.MemoryStream
$eMs = New-Object System.IO.MemoryStream
$ot = $p.StandardOutput.BaseStream.CopyToAsync($oMs)
$et = $p.StandardError.BaseStream.CopyToAsync($eMs)
$sw = $p.StandardInput
foreach ($l in $lines) {
    $sw.Write($l + "`n")
    $sw.Flush()
    Start-Sleep -Milliseconds 350
}
$done = $p.WaitForExit($CapSeconds * 1000)
if (-not $done) { try { $p.Kill() } catch { } ; Write-Output 'STATUS=KILLED_CAP' }
[System.Threading.Tasks.Task]::WaitAll(@($ot, $et))
$ob = $oMs.ToArray()
$eb = $eMs.ToArray()
$outFile = Join-Path $here ('REPL_' + $Tag + '.stdout.bin')
$errFile = Join-Path $here ('REPL_' + $Tag + '.stderr.bin')
[System.IO.File]::WriteAllBytes($outFile, $ob)
[System.IO.File]::WriteAllBytes($errFile, $eb)
Write-Output ('exe_sha256=' + $exeSha)
Write-Output ('exit_code=' + $p.ExitCode)
Write-Output ('stdout_bytes=' + $ob.Length + '  stderr_bytes=' + $eb.Length)
Write-Output ('stdout_sha256=' + (Get-FileHash -LiteralPath $outFile -Algorithm SHA256).Hash)
Write-Output ('stdout_hex=' + (($ob | ForEach-Object { '{0:X2}' -f $_ }) -join ''))
Write-Output ('stdout_text=' + (([System.Text.Encoding]::UTF8.GetString($ob)) -replace "`r",'<CR>' -replace "`n",'<LF>'))
Write-Output ('stderr_text=' + (([System.Text.Encoding]::UTF8.GetString($eb)) -replace "`r",'<CR>' -replace "`n",'<LF>'))

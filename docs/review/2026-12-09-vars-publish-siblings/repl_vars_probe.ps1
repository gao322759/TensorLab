# CLI REPL vars probe: feed a list of lines (from a UTF-8 no-BOM text file) to tensorlab.exe
# with no args, then capture raw stdout/stderr bytes and exit code.
# ASCII only (PS 5.1 reads .ps1 as ANSI). One line per record; blank lines are skipped.
param(
    [Parameter(Mandatory=$true)][string]$Exe,
    [Parameter(Mandatory=$true)][string]$ExpectSha256,
    [Parameter(Mandatory=$true)][string]$Tag,
    [Parameter(Mandatory=$true)][string]$LinesFile,
    [string]$WorkDir = '',
    [int]$CapSeconds = 90,
    [int]$LineDelayMs = 400
)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$exeSha = (Get-FileHash -LiteralPath $Exe -Algorithm SHA256).Hash
if ($exeSha -ne $ExpectSha256.ToUpper()) { throw ('exe sha256 mismatch: expect=' + $ExpectSha256.ToUpper() + ' actual=' + $exeSha) }
if (-not (Test-Path $LinesFile)) { throw ('lines file not found: ' + $LinesFile) }
if ([string]::IsNullOrWhiteSpace($WorkDir)) { $WorkDir = $here }
$lines = New-Object System.Collections.Generic.List[string]
foreach ($raw in [System.IO.File]::ReadAllLines($LinesFile)) {
    if ($raw.Trim().Length -eq 0) { continue }
    if ($raw.TrimStart().StartsWith('#')) { continue }
    $lines.Add($raw)
}
$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = $Exe
$psi.Arguments = ''
$psi.UseShellExecute = $false
$psi.RedirectStandardInput = $true
$psi.RedirectStandardOutput = $true
$psi.RedirectStandardError = $true
$psi.WorkingDirectory = $WorkDir
$p = [System.Diagnostics.Process]::Start($psi)
$oMs = New-Object System.IO.MemoryStream
$eMs = New-Object System.IO.MemoryStream
$ot = $p.StandardOutput.BaseStream.CopyToAsync($oMs)
$et = $p.StandardError.BaseStream.CopyToAsync($eMs)
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
foreach ($l in $lines) {
    $b = $utf8NoBom.GetBytes($l + "`n")
    $p.StandardInput.BaseStream.Write($b, 0, $b.Length)
    $p.StandardInput.BaseStream.Flush()
    Start-Sleep -Milliseconds $LineDelayMs
}
$p.StandardInput.Close()
$done = $p.WaitForExit($CapSeconds * 1000)
if (-not $done) { try { $p.Kill() } catch { } ; Write-Output 'STATUS=KILLED_CAP' }
[System.Threading.Tasks.Task]::WaitAll(@($ot, $et))
$ob = $oMs.ToArray()
$eb = $eMs.ToArray()
$outFile = Join-Path $here ('CLIREPL_' + $Tag + '.stdout.bin')
$errFile = Join-Path $here ('CLIREPL_' + $Tag + '.stderr.bin')
[System.IO.File]::WriteAllBytes($outFile, $ob)
[System.IO.File]::WriteAllBytes($errFile, $eb)
Write-Output ('exe=' + $Exe)
Write-Output ('exe_sha256=' + $exeSha)
Write-Output ('lines_file=' + $LinesFile)
Write-Output ('lines_count=' + $lines.Count)
Write-Output ('exit_code=' + $p.ExitCode)
Write-Output ('stdout_bytes=' + $ob.Length + '  stderr_bytes=' + $eb.Length)
Write-Output ('stdout_sha256=' + (Get-FileHash -LiteralPath $outFile -Algorithm SHA256).Hash)
Write-Output ('stderr_sha256=' + (Get-FileHash -LiteralPath $errFile -Algorithm SHA256).Hash)
Write-Output '--- stdout text (CR/LF marked) ---'
Write-Output (([System.Text.Encoding]::UTF8.GetString($ob)) -replace "`r",'<CR>' -replace "`n",'<LF>')
Write-Output '--- stderr text (CR/LF marked) ---'
Write-Output (([System.Text.Encoding]::UTF8.GetString($eb)) -replace "`r",'<CR>' -replace "`n",'<LF>')

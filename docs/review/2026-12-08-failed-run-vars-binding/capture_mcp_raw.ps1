# Generic tl-mcp-server stdio driver: feed a file of NDJSON JSON-RPC request lines,
# capture raw stdout/stderr bytes and exit code. ASCII only (PS 5.1 reads .ps1 as ANSI).
# Blank lines and lines starting with '#' are skipped.
param(
    [Parameter(Mandatory=$true)][string]$Exe,
    [Parameter(Mandatory=$true)][string]$ExpectSha256,
    [Parameter(Mandatory=$true)][string]$Tag,
    [Parameter(Mandatory=$true)][string]$LinesFile,
    [string]$WorkDir = '',
    [int]$CapSeconds = 120
)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$exeSha = (Get-FileHash -LiteralPath $Exe -Algorithm SHA256).Hash
if ($exeSha -ne $ExpectSha256.ToUpper()) { throw ('exe sha256 mismatch: expect=' + $ExpectSha256.ToUpper() + ' actual=' + $exeSha) }
if (-not (Test-Path $LinesFile)) { throw ('lines file not found: ' + $LinesFile) }
if ([string]::IsNullOrWhiteSpace($WorkDir)) { $WorkDir = (Resolve-Path (Join-Path $here '..\..\..')).Path }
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
$inBytes = New-Object System.IO.MemoryStream
foreach ($l in $lines) {
    $b = $utf8NoBom.GetBytes($l + "`n")
    $inBytes.Write($b, 0, $b.Length)
}
$raw = $inBytes.ToArray()
# Raw UTF-8 bytes: PS 5.1 StandardInput default encoding is the console codepage and the
# server rejects such a stream ("stream did not contain valid UTF-8").
$p.StandardInput.BaseStream.Write($raw, 0, $raw.Length)
$p.StandardInput.BaseStream.Flush()
$p.StandardInput.Close()
$done = $p.WaitForExit($CapSeconds * 1000)
if (-not $done) { try { $p.Kill() } catch { } ; Write-Output 'STATUS=KILLED_CAP' }
[System.Threading.Tasks.Task]::WaitAll(@($ot, $et))
$ob = $oMs.ToArray()
$eb = $eMs.ToArray()
$outFile = Join-Path $here ('MCPRAW_' + $Tag + '.stdout.bin')
$errFile = Join-Path $here ('MCPRAW_' + $Tag + '.stderr.bin')
[System.IO.File]::WriteAllBytes($outFile, $ob)
[System.IO.File]::WriteAllBytes($errFile, $eb)
Write-Output ('mcp_exe=' + $Exe)
Write-Output ('mcp_exe_sha256=' + $exeSha)
Write-Output ('lines_file=' + $LinesFile)
Write-Output ('lines_count=' + $lines.Count)
Write-Output ('exit_code=' + $p.ExitCode)
Write-Output ('stdout_bytes=' + $ob.Length + '  stderr_bytes=' + $eb.Length)
Write-Output ('stdout_sha256=' + (Get-FileHash -LiteralPath $outFile -Algorithm SHA256).Hash)
Write-Output ('stderr_sha256=' + (Get-FileHash -LiteralPath $errFile -Algorithm SHA256).Hash)
$hex = ''
$n = [math]::Min(96, $eb.Length)
for ($i = 0; $i -lt $n; $i++) { $hex += ('{0:X2}' -f $eb[$i]) }
Write-Output ('stderr_hex_head=' + $hex)
Write-Output '--- stdout text (LF split per response) ---'
$txt = [System.Text.Encoding]::UTF8.GetString($ob)
foreach ($ln in ($txt -split "`n")) {
    if ($ln.Length -eq 0) { continue }
    Write-Output ('RESP ' + $ln)
}
Write-Output '--- stderr text ---'
Write-Output (([System.Text.Encoding]::UTF8.GetString($eb)) -replace "`r",'<CR>' -replace "`n",'<LF>')

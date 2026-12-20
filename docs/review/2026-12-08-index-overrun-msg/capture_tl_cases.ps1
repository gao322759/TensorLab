# Byte-level capture of tensorlab.exe run results for one case list.
# Writes raw stdout/stderr bytes to files (never console transcription),
# records exit code + sha256 + hex head. ASCII only (PS 5.1 reads .ps1 as ANSI).
# Files are tagged; nothing is overwritten across exe versions.
param(
    [Parameter(Mandatory=$true)][string]$Exe,
    [Parameter(Mandatory=$true)][string]$ExpectSha256,
    [Parameter(Mandatory=$true)][string]$Tag,
    [Parameter(Mandatory=$true)][string]$Cases
)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$exeSha = (Get-FileHash -LiteralPath $Exe -Algorithm SHA256).Hash
if ($exeSha -ne $ExpectSha256.ToUpper()) {
    throw ('exe sha256 mismatch: expect=' + $ExpectSha256.ToUpper() + ' actual=' + $exeSha)
}
$repo = (Resolve-Path (Join-Path $here '..\..\..')).Path
$rows = New-Object System.Collections.Generic.List[string]
$rows.Add('#meta captured_at=' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
$rows.Add('#meta exe=' + $Exe)
$rows.Add('#meta exe_sha256=' + $exeSha)
$rows.Add('#meta exe_bytes=' + (Get-Item -LiteralPath $Exe).Length)
$rows.Add('#meta exe_mtime=' + (Get-Item -LiteralPath $Exe).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))
$rows.Add('case	exit	stdout_bytes	stderr_bytes	stdout_sha256	stderr_sha256	repo-relative script')

foreach ($c in ($Cases -split ',')) {
    $c = $c.Trim()
    if ($c -eq '') { continue }
    $script = Join-Path $here ($c + '.m')
    if (-not (Test-Path $script)) { throw ('case not found: ' + $script) }
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $Exe
    $psi.Arguments = 'run "' + $script + '"'
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.WorkingDirectory = $repo
    $p = [System.Diagnostics.Process]::Start($psi)
    $outMs = New-Object System.IO.MemoryStream
    $errMs = New-Object System.IO.MemoryStream
    $buf = New-Object byte[] 65536
    $outTask = $p.StandardOutput.BaseStream.CopyToAsync($outMs)
    $errTask = $p.StandardError.BaseStream.CopyToAsync($errMs)
    [System.Threading.Tasks.Task]::WaitAll(@($outTask, $errTask))
    $p.WaitForExit()
    $outBytes = $outMs.ToArray()
    $errBytes = $errMs.ToArray()
    $outFile = Join-Path $here ('TL_' + $Tag + '_' + $c + '.stdout.bin')
    $errFile = Join-Path $here ('TL_' + $Tag + '_' + $c + '.stderr.bin')
    [System.IO.File]::WriteAllBytes($outFile, $outBytes)
    [System.IO.File]::WriteAllBytes($errFile, $errBytes)
    $osha = (Get-FileHash -LiteralPath $outFile -Algorithm SHA256).Hash
    $esha = (Get-FileHash -LiteralPath $errFile -Algorithm SHA256).Hash
    $rows.Add($c + "`t" + $p.ExitCode + "`t" + $outBytes.Length + "`t" + $errBytes.Length + "`t" + $osha + "`t" + $esha + "`t" + ('docs\review\2026-12-08-index-overrun-msg\' + $c + '.m'))
    $escOut = ([System.Text.Encoding]::UTF8.GetString($outBytes)) -replace "`r",'<CR>' -replace "`n",'<LF>'
    $escErr = ([System.Text.Encoding]::UTF8.GetString($errBytes)) -replace "`r",'<CR>' -replace "`n",'<LF>'
    ($c + '  exit=' + $p.ExitCode)
    ('   stdout[' + $outBytes.Length + 'B]=' + $escOut)
    ('   stderr[' + $errBytes.Length + 'B]=' + $escErr)
}
('--- rows ---')
$rows | ForEach-Object { $_ }
[System.IO.File]::WriteAllLines((Join-Path $here ('tl_index_overrun_' + $Tag + '.tsv')), $rows, (New-Object System.Text.UTF8Encoding($false)))

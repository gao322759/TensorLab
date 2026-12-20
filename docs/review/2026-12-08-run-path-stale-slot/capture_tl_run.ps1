# Byte-level capture of tensorlab.exe `run <script.m>` results for a case list.
# Raw bytes to files (never console transcription), plus exit code + sha256 + hex of stdout.
# Files are tagged; nothing is overwritten across exe versions.
# ASCII only (PS 5.1 reads .ps1 as ANSI).
param(
    [Parameter(Mandatory=$true)][string]$Exe,
    [Parameter(Mandatory=$true)][string]$ExpectSha256,
    [Parameter(Mandatory=$true)][string]$Tag,
    [Parameter(Mandatory=$true)][string]$Cases,
    [string]$TsvName = ''
)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$utf8 = New-Object System.Text.UTF8Encoding($false)
$exeSha = (Get-FileHash -LiteralPath $Exe -Algorithm SHA256).Hash
if ($exeSha -ne $ExpectSha256.ToUpper()) {
    throw ('exe sha256 mismatch: expect=' + $ExpectSha256.ToUpper() + ' actual=' + $exeSha)
}
$repo = (Resolve-Path (Join-Path $here '..\..\..')).Path
if ([string]::IsNullOrWhiteSpace($TsvName)) { $TsvName = 'tl_run_path_' + $Tag + '.tsv' }
$rows = New-Object System.Collections.Generic.List[string]
$rows.Add('#meta captured_at=' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
$rows.Add('#meta exe=' + $Exe)
$rows.Add('#meta exe_sha256=' + $exeSha)
$rows.Add('#meta exe_bytes=' + (Get-Item -LiteralPath $Exe).Length)
$rows.Add('#meta exe_mtime=' + (Get-Item -LiteralPath $Exe).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))
$rows.Add('case' + "`t" + 'exit' + "`t" + 'stdout_bytes' + "`t" + 'stderr_bytes' + "`t" + 'stdout_sha256' + "`t" + 'stderr_sha256' + "`t" + 'stdout_hex')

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
    $ot = $p.StandardOutput.BaseStream.CopyToAsync($outMs)
    $et = $p.StandardError.BaseStream.CopyToAsync($errMs)
    [System.Threading.Tasks.Task]::WaitAll(@($ot, $et))
    $p.WaitForExit()
    $ob = $outMs.ToArray()
    $eb = $errMs.ToArray()
    $outFile = Join-Path $here ('TL_' + $Tag + '_' + $c + '.stdout.bin')
    $errFile = Join-Path $here ('TL_' + $Tag + '_' + $c + '.stderr.bin')
    [System.IO.File]::WriteAllBytes($outFile, $ob)
    [System.IO.File]::WriteAllBytes($errFile, $eb)
    $osha = (Get-FileHash -LiteralPath $outFile -Algorithm SHA256).Hash
    $esha = (Get-FileHash -LiteralPath $errFile -Algorithm SHA256).Hash
    $hex = ''
    foreach ($x in $ob) { $hex += ('{0:X2}' -f $x) }
    $rows.Add($c + "`t" + $p.ExitCode + "`t" + $ob.Length + "`t" + $eb.Length + "`t" + $osha + "`t" + $esha + "`t" + $hex)
    ($c + '  exit=' + $p.ExitCode + '  stdout=' + $ob.Length + 'B  stderr=' + $eb.Length + 'B')
    ('   stdout_text=' + (([System.Text.Encoding]::UTF8.GetString($ob)) -replace "`r",'<CR>' -replace "`n",'<LF>'))
    ('   stderr_text=' + (([System.Text.Encoding]::UTF8.GetString($eb)) -replace "`r",'<CR>' -replace "`n",'<LF>'))
}
('--- rows ---')
$rows | ForEach-Object { $_ }
[System.IO.File]::WriteAllLines((Join-Path $here $TsvName), $rows, $utf8)

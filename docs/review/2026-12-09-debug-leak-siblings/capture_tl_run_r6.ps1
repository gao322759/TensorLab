# Byte-level capture of tensorlab.exe `run <script.m>` results for a case list.
# Raw bytes to files (never console transcription), plus exit code + sha256 + hex of stdout.
# Files are tagged; nothing is overwritten across exe versions.
# ASCII only (PS 5.1 reads .ps1 as ANSI).
param(
    [Parameter(Mandatory=$true)][string]$Exe,
    [Parameter(Mandatory=$true)][string]$ExpectSha256,
    [Parameter(Mandatory=$true)][string]$Tag,
    [Parameter(Mandatory=$true)][string]$Cases,
    [string]$TsvName = '',
    [int]$TimeoutMs = 180000,
    # '' = do not pass --compat-mode at all (keeps the CLI default path);
    # 'matlab' / 'runmat' = pass --compat-mode <mode> explicitly (R6 addition).
    [ValidateSet('','matlab','runmat')][string]$CompatMode = ''
)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$utf8 = New-Object System.Text.UTF8Encoding($false)
$exeSha = (Get-FileHash -LiteralPath $Exe -Algorithm SHA256).Hash
if ($exeSha -ne $ExpectSha256.ToUpper()) {
    throw ('exe sha256 mismatch: expect=' + $ExpectSha256.ToUpper() + ' actual=' + $exeSha)
}
$repo = (Resolve-Path (Join-Path $here '..\..\..')).Path
if ([string]::IsNullOrWhiteSpace($TsvName)) { $TsvName = 'tl_display_' + $Tag + '.tsv' }
$rows = New-Object System.Collections.Generic.List[string]
$rows.Add('#meta captured_at=' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
$rows.Add('#meta exe=' + $Exe)
$rows.Add('#meta exe_sha256=' + $exeSha)
$rows.Add('#meta exe_bytes=' + (Get-Item -LiteralPath $Exe).Length)
$rows.Add('#meta exe_mtime=' + (Get-Item -LiteralPath $Exe).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'))
$rows.Add('case' + "`t" + 'exit' + "`t" + 'stdout_bytes' + "`t" + 'stderr_bytes' + "`t" + 'stdout_sha256' + "`t" + 'stderr_sha256' + "`t" + 'stdout_hex' + "`t" + 'elapsed_ms')
$rows.Add('#meta timeout_ms=' + $TimeoutMs + '  (CLI arg --timeout-ms; default would be TENSORLAB_RUN_TIMEOUT_MS=30000)')
$totalMs = 0
$swTotal = [System.Diagnostics.Stopwatch]::StartNew()

foreach ($c in ($Cases -split ',')) {
    $c = $c.Trim()
    if ($c -eq '') { continue }
    $script = Join-Path $here ($c + '.m')
    if (-not (Test-Path $script)) { throw ('case not found: ' + $script) }
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $Exe
    $argTail = ''
    if ($CompatMode -ne '') { $argTail = ' --compat-mode ' + $CompatMode }
    $psi.Arguments = 'run "' + $script + '" --timeout-ms ' + $TimeoutMs + $argTail
    # Belt-and-braces: the CLI reads --timeout-ms first, then TENSORLAB_RUN_TIMEOUT_MS.
    # Setting the env var too keeps the intent visible even if arg parsing ever changes.
    $psi.EnvironmentVariables['TENSORLAB_RUN_TIMEOUT_MS'] = [string]$TimeoutMs
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.WorkingDirectory = $repo
    $swCase = [System.Diagnostics.Stopwatch]::StartNew()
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
    $rows.Add($c + "`t" + $p.ExitCode + "`t" + $ob.Length + "`t" + $eb.Length + "`t" + $osha + "`t" + $esha + "`t" + $hex + "`t" + $swCase.ElapsedMilliseconds)
    $totalMs += $swCase.ElapsedMilliseconds
    ($c + '  exit=' + $p.ExitCode + '  stdout=' + $ob.Length + 'B  stderr=' + $eb.Length + 'B  elapsed_ms=' + $swCase.ElapsedMilliseconds)
    ('   stdout_text=' + (([System.Text.Encoding]::UTF8.GetString($ob)) -replace "`r",'<CR>' -replace "`n",'<LF>'))
    ('   stderr_text=' + (([System.Text.Encoding]::UTF8.GetString($eb)) -replace "`r",'<CR>' -replace "`n",'<LF>'))
}
('--- rows ---')
$swTotal.Stop()
$rows.Add('#meta cases_total_elapsed_ms=' + $totalMs + '  wall_elapsed_ms=' + $swTotal.ElapsedMilliseconds + '  case_count=' + (($Cases -split ',' | Where-Object { $_.Trim() -ne '' }).Count))
$rows | ForEach-Object { $_ }
[System.IO.File]::WriteAllLines((Join-Path $here $TsvName), $rows, $utf8)

# Byte-level capture of a single MATLAB -batch run (raw stdout/stderr, no transcoding).
# ASCII only (PS 5.1 reads .ps1 as ANSI). Self-imposed wall limit; on timeout the process tree is killed.
param(
    [Parameter(Mandatory=$true)][string]$Exe,
    [Parameter(Mandatory=$true)][string]$BatchCode,
    [Parameter(Mandatory=$true)][string]$OutPrefix,
    [int]$TimeoutSec = 120,
    [string]$WorkDir = ''
)
$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($WorkDir)) { $WorkDir = $PSScriptRoot }
$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = $Exe
$psi.Arguments = '-batch "' + $BatchCode + '"'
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
$finished = $p.WaitForExit($TimeoutSec * 1000)
$timedOut = $false
if (-not $finished) {
    $timedOut = $true
    try { $p.Kill() } catch { }
    [System.Threading.Tasks.Task]::WaitAll(@($ot, $et))
} else {
    [System.Threading.Tasks.Task]::WaitAll(@($ot, $et))
}
$sw.Stop()
$ob = $outMs.ToArray()
$eb = $errMs.ToArray()
$outFile = $OutPrefix + '.stdout.bin'
$errFile = $OutPrefix + '.stderr.bin'
[System.IO.File]::WriteAllBytes($outFile, $ob)
[System.IO.File]::WriteAllBytes($errFile, $eb)
$meta = New-Object System.Collections.Generic.List[string]
$meta.Add('captured_at=' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
$meta.Add('exe=' + $Exe)
$meta.Add('exe_bytes=' + (Get-Item -LiteralPath $Exe).Length)
$meta.Add('exe_sha256=' + (Get-FileHash -LiteralPath $Exe -Algorithm SHA256).Hash)
$meta.Add('batch_code=' + $BatchCode)
$meta.Add('work_dir=' + $WorkDir)
$meta.Add('timeout_sec=' + $TimeoutSec)
$meta.Add('timed_out=' + $timedOut)
$meta.Add('wall_ms=' + $sw.ElapsedMilliseconds)
$meta.Add('stdout_bytes=' + $ob.Length)
$meta.Add('stderr_bytes=' + $eb.Length)
$meta.Add('stdout_sha256=' + (Get-FileHash -LiteralPath $outFile -Algorithm SHA256).Hash)
$meta.Add('stderr_sha256=' + (Get-FileHash -LiteralPath $errFile -Algorithm SHA256).Hash)
$meta.Add('stdout_first4_hex=' + (($ob[0..([Math]::Min(3,$ob.Length-1))] | ForEach-Object { '{0:X2}' -f $_ }) -join ' '))
$meta.Add('stderr_first4_hex=' + (($eb[0..([Math]::Min(3,$eb.Length-1))] | ForEach-Object { '{0:X2}' -f $_ }) -join ' '))
$meta | ForEach-Object { $_ }
$meta | ForEach-Object { $_ } | Set-Content -LiteralPath ($OutPrefix + '.meta.txt') -Encoding ASCII
('--- stdout (from raw bytes) ---')
('stdout_text=' + (([System.Text.Encoding]::UTF8.GetString($ob)) -replace "`r",'<CR>' -replace "`n",'<LF>'))
('stderr_text=' + (([System.Text.Encoding]::UTF8.GetString($eb)) -replace "`r",'<CR>' -replace "`n",'<LF>'))
if ($timedOut) { 'TIMEOUT_REACHED process killed' }

# Build tl-cli + tl-mcp-server serially and record the exit code into a done file.
# ASCII only (PS 5.1 reads .ps1 as ANSI) -- the repo path (which contains non-ASCII characters)
# is passed in as a parameter at call time, never embedded in this file.
# Rules honoured: -j 1, detached from the caller, no CARGO_PROFILE_* / RUSTFLAGS mutation,
# TEMP/TMP redirected to F: (pitfall 42), done file written with an explicit EXIT= line.
#
# 2026-12-09: Start-Process -PassThru returned an EMPTY ExitCode on the fmt1 run (done file read
# "EXIT=" while cargo really exited non-zero), so the exit code is now taken from a
# System.Diagnostics.Process object with async stream reads -- the same pattern the capture
# scripts use, which reports $proc.ExitCode reliably.
param(
    [Parameter(Mandatory=$true)][string]$Repo,
    [Parameter(Mandatory=$true)][string]$Tag,
    [string]$Cargo = 'C:\Users\admin\.cargo\bin\cargo.exe',
    [string]$PkgArgs = 'build -j 1 -p tl-cli --bin tensorlab',
    [string]$EvidenceFiles = '',
    [int]$MaxMinutes = 40
)
$ErrorActionPreference = 'Stop'
if (-not (Test-Path $Cargo)) { throw ('cargo not found: ' + $Cargo) }
$tmp = Join-Path $Repo ('.tmp\temp_' + $Tag)
if (-not (Test-Path $tmp)) { New-Item -ItemType Directory -Path $tmp -Force | Out-Null }
$env:TEMP = $tmp
$env:TMP = $tmp
$log = Join-Path $Repo ('.tmp\build_' + $Tag + '.log')
$done = Join-Path $Repo ('.tmp\done_' + $Tag + '.txt')
if (Test-Path $log) { Remove-Item -LiteralPath $log -Force }
if (Test-Path ($log + '.err')) { Remove-Item -LiteralPath ($log + '.err') -Force }
if (Test-Path $done) { Remove-Item -LiteralPath $done -Force }

$psi = New-Object System.Diagnostics.ProcessStartInfo
$psi.FileName = $Cargo
$psi.Arguments = $PkgArgs
$psi.UseShellExecute = $false
$psi.RedirectStandardOutput = $true
$psi.RedirectStandardError = $true
$psi.WorkingDirectory = $Repo

$started = Get-Date
$proc = [System.Diagnostics.Process]::Start($psi)

# --- start record: written as soon as the build process exists, so the provenance of
#     this run is on disk even if the build later dies. Includes the sha256 of the source-side
#     evidence files used to decide the tree was clean enough to build.
$head = New-Object System.Collections.Generic.List[string]
$head.Add('BUILD_START tag=' + $Tag)
$head.Add('started=' + $started.ToString('yyyy-MM-dd HH:mm:ss'))
$head.Add('cwd=' + $Repo)
$head.Add('cargo=' + $Cargo)
$head.Add('args=' + $PkgArgs)
$head.Add('cargo_pid=' + $proc.Id)
$head.Add('cargo_version=' + (& $Cargo '--version'))
$head.Add('TEMP=' + $tmp)
$head.Add('TMP=' + $tmp)
if (-not [string]::IsNullOrWhiteSpace($EvidenceFiles)) {
    $head.Add('--- source-side evidence (bytes / sha256) ---')
    foreach ($e in ($EvidenceFiles -split ',')) {
        $e = $e.Trim()
        if ($e -eq '') { continue }
        if (-not (Test-Path $e)) { $head.Add('MISSING ' + $e); continue }
        $head.Add(('{0}  bytes={1}  sha256={2}' -f $e, (Get-Item -LiteralPath $e).Length, (Get-FileHash -LiteralPath $e -Algorithm SHA256).Hash))
    }
}
$startFile = Join-Path $Repo ('.tmp\start_' + $Tag + '.txt')
[System.IO.File]::WriteAllLines($startFile, $head, (New-Object System.Text.UTF8Encoding($false)))
$head | ForEach-Object { $_ }
Write-Output ('WROTE=' + $startFile)

$outTask = $proc.StandardOutput.ReadToEndAsync()
$errTask = $proc.StandardError.ReadToEndAsync()
# Bounded wait instead of a bare WaitForExit(): numeric's dump build finished at 02:47 but its
# waiter hung and the shell had to be killed by hand, so done.txt never got an EXIT= line.
# $MaxMinutes is a hard ceiling; on overrun the child is killed and EXIT=-1 is recorded.
$maxMs = $MaxMinutes * 60 * 1000
$exitedOk = $proc.WaitForExit($maxMs)
if ($exitedOk) { $code = $proc.ExitCode } else { try { $proc.Kill() } catch { }; $code = -1 }
$finished = Get-Date

$utf8 = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllText($log, $outTask.Result, $utf8)
[System.IO.File]::WriteAllText(($log + '.err'), $errTask.Result, $utf8)

$elapsed = [int]($finished - $started).TotalSeconds
# ARTIFACT_FRESH guards against the silent NO-OP build: if cargo decides everything is up to date
# (e.g. a reverted source restored by file copy carries an OLD mtime, older than the existing
# binary), it prints "Finished ... in 2.18s" and exits 0 while the old binary stays in place.
# EXIT=0 alone therefore does NOT prove a rebuild happened -- the binary must be newer than the
# start timestamp.
$exePath = Join-Path $Repo 'target\debug\tensorlab.exe'
$fresh = 'NO_EXE'
$exeBytes = ''
$exeMtime = ''
if (Test-Path $exePath) {
    $exeFi = Get-Item -LiteralPath $exePath
    $exeBytes = $exeFi.Length
    $exeMtime = $exeFi.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')
    if ($exeFi.LastWriteTime -gt $started) { $fresh = 'yes' } else { $fresh = 'no' }
}
$lines = New-Object System.Collections.Generic.List[string]
$lines.Add('EXIT=' + $code)
$lines.Add('TAG=' + $Tag)
$lines.Add('ARTIFACT_FRESH=' + $fresh)
$lines.Add('EXE_BYTES=' + $exeBytes)
$lines.Add('EXE_MTIME=' + $exeMtime)
$lines.Add('TIMED_OUT=' + (-not $exitedOk))
$lines.Add('MAX_MINUTES=' + $MaxMinutes)
$lines.Add('STARTED=' + $started.ToString('yyyy-MM-dd HH:mm:ss'))
$lines.Add('FINISHED=' + $finished.ToString('yyyy-MM-dd HH:mm:ss'))
$lines.Add('ELAPSED_SEC=' + $elapsed)
$lines.Add('ARGS=' + $PkgArgs)
$lines.Add('CARGO_PID=' + $proc.Id)
$lines.Add('TEMP=' + $tmp)
$lines.Add('CWD=' + $Repo)
[System.IO.File]::WriteAllLines($done, $lines, $utf8)
$lines | ForEach-Object { $_ }

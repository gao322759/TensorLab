# r12_test_checkpoint.ps1  (ASCII only) -- the three items team-leader requires at each 15-min decision point.
# (a) all rustc PIDs + StartTime   (b) cargo test log last 5 lines + bytes + sha256 + mtime
# (c) count of target\debug\deps\*.rlib with mtime inside the last 15 min + newest 3 (name / mtime / size).
# NOTE: (c) deliberately does NOT compute sha256 for rlibs (forbidden inside the window).
$ProjectRoot = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)))
$LogPath = 'F:\tl_tmp\r12\gate-cargo-test.log'
$DepsDir = Join-Path $ProjectRoot 'target\debug\deps'

'=== CHECKPOINT {0} ===' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff')

'(a) RUSTC_PROCS'
$RustcProcs = @(Get-Process -Name rustc -ErrorAction SilentlyContinue)
if ($RustcProcs.Count -eq 0) { '  NONE' } else {
  $RustcProcs | Sort-Object StartTime | ForEach-Object { '  PID={0} START={1}' -f $_.Id, $_.StartTime.ToString('HH:mm:ss.fff') }
}
'  RUSTC_COUNT={0}' -f $RustcProcs.Count

'(b) CARGO_TEST_LOG'
if (Test-Path -LiteralPath $LogPath) {
  # The log is still being appended by the running cargo process -> open with FILE SHARE READ|WRITE
  # (plain ReadAllBytes throws IOException "file is being used by another process").
  $LogStream = [IO.File]::Open($LogPath, [IO.FileMode]::Open, [IO.FileAccess]::Read, ([IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete))
  $LogMemory = New-Object IO.MemoryStream
  $LogStream.CopyTo($LogMemory)
  $LogStream.Close()
  $LogBytes = $LogMemory.ToArray()
  $LogSha = (([Security.Cryptography.SHA256]::Create().ComputeHash([byte[]]$LogBytes)) | ForEach-Object { $_.ToString('X2') }) -join ''
  '  BYTES={0} SHA256={1} MTIME={2}' -f $LogBytes.Length, $LogSha, (Get-Item -LiteralPath $LogPath).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss.fff')
  $TailLines = @(Get-Content -LiteralPath $LogPath -Tail 5)
  foreach ($OneLine in $TailLines) { '  | ' + $OneLine }
  $ExitHit = @(Get-Content -LiteralPath $LogPath | Select-String -Pattern '^EXIT=')
  if ($ExitHit.Count -gt 0) { '  EXIT_LINE_FOUND=' + $ExitHit[0].Line } else { '  EXIT_LINE_FOUND=NONE' }
} else { '  LOG_MISSING' }

'(c) DEPS_RLIB_LAST_15MIN'
if (Test-Path -LiteralPath $DepsDir) {
  $CutTime = (Get-Date).AddMinutes(-15)
  $RecentRlibs = @(Get-ChildItem -LiteralPath $DepsDir -Filter '*.rlib' -File -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -gt $CutTime })
  '  CHANGED_LAST_15MIN_COUNT={0}' -f $RecentRlibs.Count
  $RecentRlibs | Sort-Object LastWriteTime -Descending | Select-Object -First 3 | ForEach-Object { '  NEWEST {0} MTIME={1} SIZE={2}' -f $_.Name, $_.LastWriteTime.ToString('HH:mm:ss.fff'), $_.Length }
} else { '  DEPS_DIR_MISSING' }

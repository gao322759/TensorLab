# r13 layers gate - PREPARED ONLY, NOT RUN (r13 window owns the build lock).
# Owner: platform-eng-lead.  Purpose: re-run `cargo xtask -- layers` in an EXCLUSIVE window
# after r13 closes, with hard-coded window and exit-code assertions.
#
# Hard rules baked in (do not weaken):
#   R1  Exclusive window: no cargo / rustup / rustc may exist before start; abort otherwise.
#   R2  Nothing in this script may stop a process. Killing rustup also kills a same-moment
#       cargo child (pit 105) -> the gate result becomes EXIT=-1 / 1s / empty = INVALID.
#   R3  Exit code must be exactly 0 (natural). Any negative code means "terminated" (pit 104)
#       and is INVALID, never "failed".
#   R4  Files are read through a shared handle (cargo may still hold the log) - pit 106.
#   R5  Duration < 2 s with empty output => INVALID (terminated / never really started).
#   R6  Triple is reported with BYTES / SHA256 / LF / CR / BARE_LF / BOM + local time.
param(
    [string]$Tag = 'r13b'
)
$ErrorActionPreference = 'Stop'
$ScriptRoot = $PSScriptRoot
$Root = (Resolve-Path (Join-Path $ScriptRoot '..\..\..')).Path
$LogDir = 'F:\tl_tmp\r13'
if (-not (Test-Path -LiteralPath $LogDir)) { New-Item -ItemType Directory -Path $LogDir -Force | Out-Null }
$LogPath = Join-Path $LogDir ("layers-gate-$Tag.log")

function Get-Triple([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) { return "MISSING $Path" }
    $Stream = [IO.File]::Open($Path, [IO.FileMode]::Open, [IO.FileAccess]::Read,
        ([IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete))
    try {
        $MemoryStream = New-Object IO.MemoryStream
        $Stream.CopyTo($MemoryStream)
        [byte[]]$Bytes = $MemoryStream.ToArray()
        $MemoryStream.Dispose()
    } finally { $Stream.Dispose() }
    $Sha = (New-Object Security.Cryptography.SHA256Managed).ComputeHash($Bytes)
    $ShaHex = -join ($Sha | ForEach-Object { $_.ToString('x2') })
    $Lf = 0; $Cr = 0; $BareLf = 0
    for ($Index = 0; $Index -lt $Bytes.Length; $Index++) {
        if ($Bytes[$Index] -eq 10) { $Lf += 1; if ($Index -eq 0 -or $Bytes[$Index - 1] -ne 13) { $BareLf += 1 } }
        if ($Bytes[$Index] -eq 13) { $Cr += 1 }
    }
    $Bom = 'no'
    if ($Bytes.Length -ge 3 -and $Bytes[0] -eq 0xEF -and $Bytes[1] -eq 0xBB -and $Bytes[2] -eq 0xBF) { $Bom = 'yes' }
    if ($ShaHex.Length -ne 64) { throw "SHA256 length != 64: $ShaHex" }
    return ("BYTES=$($Bytes.Length) SHA256=$($ShaHex.ToUpper()) LF=$Lf CR=$Cr BARE_LF=$BareLf BOM=$Bom")
}

# ---- R1 exclusive-window precheck (read only, never stops anything)
$Blockers = @(Get-Process -Name cargo, rustup, rustc -ErrorAction SilentlyContinue)
if ($Blockers.Count -ne 0) {
    "PRECHECK=BLOCKED PROCS_N=$($Blockers.Count)"
    foreach ($OneProc in $Blockers) { "  BLOCKER|$($OneProc.ProcessName)|PID=$($OneProc.Id)" }
    "VERDICT=NOT_RUN reason=window_not_exclusive"
    exit 3
}
"PRECHECK=OK PROCS_N=0"
"CARGO_TARGET_DIR_SET=$([bool]$env:CARGO_TARGET_DIR)"

$Begin = Get-Date
"=== BEGIN layers-gate tag=$Tag at $($Begin.ToString('yyyy-MM-dd HH:mm:ss.fff')) ==="
"CWD=$Root"
"ARGS=run -p xtask -- layers"
"CONCURRENCY=none (exclusive window)"

$GateArgs = @('run', '-p', 'xtask', '--', 'layers')
Push-Location $Root
try {
    & cargo @GateArgs 2>&1 | Out-File -FilePath $LogPath -Encoding UTF8
    $GateCode = $LASTEXITCODE
} finally { Pop-Location }
$End = Get-Date
$Seconds = [math]::Round(($End - $Begin).TotalSeconds, 1)
"EXIT=$GateCode"
"DURATION_SEC=$Seconds"
Add-Content -LiteralPath $LogPath -Value ("EXIT=$GateCode")
Add-Content -LiteralPath $LogPath -Value ("=== END layers-gate $($End.ToString('yyyy-MM-dd HH:mm:ss.fff')) ===")
"TRIPLE|$(Get-Triple $LogPath)"
"SAMPLED_AT=$((Get-Date).ToString('yyyy-MM-dd HH:mm:ss.fff'))"

# ---- R3/R5 verdict
$Text = (Get-Content -LiteralPath $LogPath -Raw)
$Reasons = @()
if ($GateCode -lt 0) { $Reasons += 'negative_exit_code_means_terminated(pit104)' }
if ($GateCode -ne 0 -and $GateCode -ge 0) { $Reasons += "nonzero_exit=$GateCode" }
if ($Seconds -lt 2) { $Reasons += 'duration_lt_2s(pit105)' }
if ($Text.Trim().Length -eq 0) { $Reasons += 'empty_output' }
if ($Text -match 'Blocking waiting for file lock') { $Reasons += 'build_lock_contention(pit103)' }
if ($Text -match 'os error 1455') { $Reasons += 'commit_limit_exhausted' }
if ($Text -match 'error\[' -or $Text -match '^error:') { $Reasons += 'compiler_error_present' }

if ($Reasons.Count -eq 0) {
    "VERDICT=PASS reasons=none"
} elseif (($Reasons | Where-Object { $_ -match 'negative_exit_code|duration_lt_2s|empty_output|build_lock_contention' }).Count -gt 0) {
    "VERDICT=INVALID reasons=" + ($Reasons -join ',')
} else {
    "VERDICT=FAIL reasons=" + ($Reasons -join ',')
}

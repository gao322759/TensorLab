# ASCII-only. FOUR-STEP in-tree apply for the lastwarn patch (run ONLY inside my build window).
# For each file: temp copy -> self-check -> refresh mtime -> rename over the target.
# Aborts without touching anything if a self-check fails.
$unit = $PSScriptRoot
$p1 = Split-Path $unit -Parent
$p2 = Split-Path $p1 -Parent
$repo = Split-Path $p2 -Parent
$stage = Join-Path $unit 'patch\stage'
$dstDir = Join-Path $repo 'third_party\runmat\runmat-runtime\src\builtins\diagnostics'

$plan = @(
    @{ Name = 'warning.rs'; Marks = @('WarningAction::Display | WarningAction::Suppress', 'pub(crate) fn last_warning_snapshot()', 'pub(crate) fn replace_last_warning(', 'warning_store::push') },
    @{ Name = 'mod.rs';     Marks = @('pub mod lastwarn;') },
    @{ Name = 'lastwarn.rs'; Marks = @('name = "lastwarn"', 'LASTWARN_DESCRIPTOR', 'current_output_count()', 'Value::OutputList') }
)

function Bytes([string]$p) { return [System.IO.File]::ReadAllBytes($p) }

# ---- phase 1: stage -> temp, self-check ----
$tmpPaths = @()
foreach ($item in $plan) {
    $staged = Join-Path $stage $item.Name
    $target = Join-Path $dstDir $item.Name
    $tmp = $target + '.tmp'
    if (-not (Test-Path -LiteralPath $staged)) { 'ABORT=missing_staged_' + $item.Name; exit 2 }
    Copy-Item -LiteralPath $staged -Destination $tmp -Force
    $text = [System.IO.File]::ReadAllText($tmp)
    $ok = $true
    foreach ($mk in $item.Marks) { if (-not $text.Contains($mk)) { $ok = $false } }
    $sb = Bytes $staged
    $tb = Bytes $tmp
    $same = ($sb.Length -eq $tb.Length)
    if (-not ($ok -and $same)) { 'ABORT=selfcheck_' + $item.Name + '_marks=' + $ok + '_bytes=' + $same; exit 3 }
    'SELFCHECK_OK=' + $item.Name + '|' + $tb.Length
    $tmpPaths += $tmp
}

# ---- phase 2: refresh mtime, then rename over target ----
foreach ($item in $plan) {
    $target = Join-Path $dstDir $item.Name
    $tmp = $target + '.tmp'
    $targetBefore = if (Test-Path -LiteralPath $target) { (Get-Item -LiteralPath $target).LastWriteTimeUtc } else { [datetime]::MinValue }
    (Get-Item -LiteralPath $tmp).LastWriteTimeUtc = (Get-Date).ToUniversalTime()
    $tmpMtime = (Get-Item -LiteralPath $tmp).LastWriteTimeUtc
    Move-Item -LiteralPath $tmp -Destination $target -Force
    $after = Get-Item -LiteralPath $target
    'RENAMED=' + $item.Name + '|tmp_mtime=' + $tmpMtime.ToString('yyyy-MM-ddTHH:mm:ss.fffffffZ') + '|target_mtime=' + $after.LastWriteTimeUtc.ToString('yyyy-MM-ddTHH:mm:ss.fffffffZ') + '|mtime_moved=' + ($after.LastWriteTimeUtc -gt $targetBefore)
}

# ---- phase 3: verify landed identity == staged identity ----
foreach ($item in $plan) {
    $staged = Join-Path $stage $item.Name
    $target = Join-Path $dstDir $item.Name
    $a = Bytes $staged
    $b = Bytes $target
    $lf = 0; $cr = 0
    foreach ($x in $b) { if ($x -eq 10) { $lf++ } elseif ($x -eq 13) { $cr++ } }
    '{0}|{1}|LF{2}|CR{3}|{4}|MATCH_STAGED={5}' -f $item.Name, $b.Length, $lf, $cr, (Get-FileHash $target -Algorithm SHA256).Hash, (($a.Length -eq $b.Length) -and ((Get-FileHash $staged -Algorithm SHA256).Hash -eq (Get-FileHash $target -Algorithm SHA256).Hash))
}
'---- end ----'

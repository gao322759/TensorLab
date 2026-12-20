# _gate3_resample.ps1 -- R13 gate 3: independent re-sample of every file both lists name.
# Two modes:
#   -Manifest <a.txt>                 : emit this run's authoritative table (path | bytes | sha256 | mtime)
#   -Mine <a.txt> -Theirs <b.txt>     : compare two manifests line by line, ABORT on any mismatch
# Manifest format: one absolute path per line; blank lines and lines starting with '#' ignored.
param(
    [string]$Manifest,
    [string]$Mine,
    [string]$Theirs,
    [string]$Out = 'F:\tl_tmp\r13\gate3-resample.txt'
)
$ErrorActionPreference = 'Stop'

function Read-Manifest([string]$p) {
    if (-not (Test-Path $p)) { throw "manifest missing: $p" }
    $rows = @()
    foreach ($line in Get-Content -LiteralPath $p -Encoding UTF8) {
        $t = $line.Trim()
        if ($t -eq '' -or $t.StartsWith('#')) { continue }
        $rows += $t
    }
    return $rows
}

function Sample([string]$path) {
    if (-not (Test-Path $path)) {
        return [pscustomobject]@{ Path = $path; Bytes = -1; Sha = 'MISSING'; Mtime = 'NA' }
    }
    $bytes = [System.IO.File]::ReadAllBytes($path)
    $sha = (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash
    $mtime = (Get-Item -LiteralPath $path).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss.fff')
    return [pscustomobject]@{ Path = $path; Bytes = $bytes.Length; Sha = $sha; Mtime = $mtime }
}

if ($Mine -and $Theirs) {
    $a = Read-Manifest $Mine
    $b = Read-Manifest $Theirs
    $onlyA = $a | Where-Object { $b -notcontains $_ }
    $onlyB = $b | Where-Object { $a -notcontains $_ }
    $all = @($a + $b | Sort-Object -Unique)
    "GATE3|MINE_COUNT=$($a.Count)|THEIRS_COUNT=$($b.Count)|UNION=$($all.Count)"
    foreach ($p in $onlyA) { "SET_DIFF|only_in_mine|$p" }
    foreach ($p in $onlyB) { "SET_DIFF|only_in_theirs|$p" }
    $bad = 0
    foreach ($p in $all) {
        $s = Sample $p
        "GATE3_ROW|$($s.Path)|BYTES=$($s.Bytes)|SHA=$($s.Sha)|MTIME=$($s.Mtime)"
        if ($onlyA -contains $p -or $onlyB -contains $p) { $bad++ }
        if ($s.Bytes -lt 0) { $bad++ }
    }
    if ($bad -gt 0) { "GATE3_VERDICT|ABORT|mismatch_or_missing=$bad"; exit 1 }
    "GATE3_VERDICT|PASS|all_files_present_and_lists_agree"
    exit 0
}

if (-not $Manifest) { "ABORT|need -Manifest or -Mine/-Theirs"; exit 2 }
$paths = Read-Manifest $Manifest
$lines = @()
$lines += "GATE3_RESAMPLE|AT=$((Get-Date).ToString('yyyy-MM-dd HH:mm:ss.fff'))"
foreach ($p in $paths) {
    $s = Sample $p
    $lines += "GATE3_ROW|$($s.Path)|BYTES=$($s.Bytes)|SHA=$($s.Sha)|MTIME=$($s.Mtime)"
}
$dir = Split-Path $Out -Parent
if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir | Out-Null }
[System.IO.File]::WriteAllText($Out, (($lines -join "`n") + "`n"), (New-Object System.Text.UTF8Encoding($false)))
$lines | ForEach-Object { $_ }
"GATE3_WRITTEN|$Out|ROWS=$($paths.Count)"

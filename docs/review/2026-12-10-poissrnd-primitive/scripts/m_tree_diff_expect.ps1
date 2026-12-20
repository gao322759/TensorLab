param(
    [Parameter(Mandatory=$true)][string]$Before,
    [Parameter(Mandatory=$true)][string]$After,
    [string[]]$ExpectChanged = @(),
    [string[]]$ExpectAdded = @()
)
# Same as m_tree_diff.ps1 (the frozen ruler in 2026-12-10-l2-sind-cosd-degree) plus
# an -ExpectAdded expectation, because a NEW file is a legitimate result here and
# the original ruler treats any ADDED as NOT_OK. Read-only wrt the ruler itself.
# Keep this file ASCII-only (PowerShell 5.1 reads BOM-less .ps1 as ANSI/GBK).
$ErrorActionPreference = 'Stop'

function Read-Manifest($path) {
    if (-not (Test-Path -LiteralPath $path)) { throw ('manifest not found: ' + $path) }
    $map = @{}
    foreach ($ln in [System.IO.File]::ReadAllLines($path)) {
        if ($ln.StartsWith('#')) { continue }
        if ($ln.Trim() -eq '') { continue }
        if ($ln -notmatch '^([0-9A-Fa-f]{64})\s+(\d+)\s+(\d+)\s+(\d+)\s+(\S+)\s+(.+)$') {
            throw ('bad manifest line: ' + $ln)
        }
        $map[$matches[6]] = @{ sha = $matches[1].ToUpper(); bytes = [int64]$matches[2]; lf = [int]$matches[3]; cr = [int]$matches[4] }
    }
    return $map
}

$b = Read-Manifest $Before
$a = Read-Manifest $After
"BEFORE_FILES=$($b.Count)"
"AFTER_FILES=$($a.Count)"

$changed = New-Object System.Collections.Generic.List[string]
$removed = New-Object System.Collections.Generic.List[string]
$added   = New-Object System.Collections.Generic.List[string]
foreach ($k in ($b.Keys | Sort-Object)) {
    if (-not $a.ContainsKey($k)) { $removed.Add($k); continue }
    if ($b[$k].sha -ne $a[$k].sha) { $changed.Add($k) }
}
foreach ($k in ($a.Keys | Sort-Object)) {
    if (-not $b.ContainsKey($k)) { $added.Add($k) }
}

"CHANGED=$($changed.Count)  ADDED=$($added.Count)  REMOVED=$($removed.Count)"
'--- CHANGED ---'
foreach ($k in $changed) { "  $k  ($($b[$k].bytes) B -> $($a[$k].bytes) B)" }
'--- ADDED ---'
foreach ($k in $added) { "  $k  ($($a[$k].bytes) B  sha=$($a[$k].sha))" }
'--- REMOVED ---'
foreach ($k in $removed) { "  $k" }

$ok = $true
if ($removed.Count -ne 0) { $ok = $false; 'VERDICT_PART: REMOVED is not empty' }

if ($ExpectChanged.Count -gt 0) {
    $exp = @($ExpectChanged | ForEach-Object { $_.Trim() } | Sort-Object)
    $got = @($changed | Sort-Object)
    if ((($exp -join '|') -eq ($got -join '|'))) {
        "EXPECT_CHANGED_MATCH=True ($($exp.Count) files)"
    } else {
        $ok = $false
        'VERDICT_PART: CHANGED set != expected'
        'expected: ' + ($exp -join ' , ')
        'got     : ' + ($got -join ' , ')
    }
} else {
    if ($changed.Count -eq 0) {
        'EXPECT_CHANGED_MATCH=True (expected none, got none)'
    } else {
        $ok = $false
        'VERDICT_PART: CHANGED not empty but none expected'
    }
}

if ($ExpectAdded.Count -gt 0) {
    $expa = @($ExpectAdded | ForEach-Object { $_.Trim() } | Sort-Object)
    $gota = @($added | Sort-Object)
    if ((($expa -join '|') -eq ($gota -join '|'))) {
        "EXPECT_ADDED_MATCH=True ($($expa.Count) files)"
    } else {
        $ok = $false
        'VERDICT_PART: ADDED set != expected'
        'expected: ' + ($expa -join ' , ')
        'got     : ' + ($gota -join ' , ')
    }
} else {
    if ($added.Count -eq 0) {
        'EXPECT_ADDED_MATCH=True (expected none, got none)'
    } else {
        $ok = $false
        'VERDICT_PART: ADDED not empty but none expected'
    }
}

if ($ok) { 'VERDICT=OK' } else { 'VERDICT=NOT_OK' }
"TAKEN_AT=$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff')"

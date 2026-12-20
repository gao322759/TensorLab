# ASCII-only. Negative test: proves the anti-vacuous guards in _derive_counts.ps1 actually BITE.
# Runs on throw-away copies under TEMP; touches nothing in the repo. Exit 0 = all cases behaved.
param()
$ErrorActionPreference = 'Stop'
$src = $PSScriptRoot
$ps = 'C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe'
$files = @(
    '_derive_counts.ps1', 'tl_exact0.m', 'fold_probe.m',
    'tl_exact0.out.txt', 'ml_exact0.out.txt', 'fold_probe.out.txt', 'ml_fold_probe.out.txt',
    'G6-ACCEPTANCE-TABLE.md'
)
$root = Join-Path $env:TEMP ('g6neg_' + (Get-Date -Format 'yyyyMMdd_HHmmss'))
New-Item -ItemType Directory -Force -Path $root | Out-Null
Write-Output ("NEGTEST_ROOT={0}" -f $root)

function Prep([string]$name) {
    $d = Join-Path $root $name
    New-Item -ItemType Directory -Force -Path $d | Out-Null
    foreach ($f in $files) { Copy-Item (Join-Path $src $f) (Join-Path $d $f) -Force }
    return $d
}
function RunCase([string]$dir) {
    $out = & $ps -NoProfile -ExecutionPolicy Bypass -File (Join-Path $dir '_derive_counts.ps1') -SkipSegment 2>&1 | Out-String
    return [pscustomobject]@{ Code = $LASTEXITCODE; Text = $out }
}

$fails = New-Object System.Collections.Generic.List[string]
function Expect([string]$name, [string]$expectVerdict, [string]$expectToken, $r) {
    $okVerdict = $r.Text -match ('VERDICT=' + $expectVerdict)
    $okToken = $true
    if ($expectToken -ne '') { $okToken = $r.Text -match [regex]::Escape($expectToken) }
    $codeOk = $true
    if ($expectVerdict -eq 'PASS') { $codeOk = ($r.Code -eq 0) } else { $codeOk = ($r.Code -ne 0) }
    $ok = $okVerdict -and $okToken -and $codeOk
    $line = $r.Text -split "`n" | Where-Object { $_ -match 'VERDICT=' } | Select-Object -Last 1
    Write-Output ("CASE|{0}|EXPECT_VERDICT={1}|ACTUAL={2}|EXIT={3}|EXPECT_TOKEN={4}|TOKEN_PRESENT={5}|ASSERT={6}" -f $name, $expectVerdict, $line.Trim(), $r.Code, $expectToken, $okToken, $ok)
    if (-not $ok) { $fails.Add($name) }
}

# C0 control: unmodified copy must still PASS (guards must not be trigger-happy)
$d = Prep 'C0_control'
Expect 'C0_control' 'PASS' 'OUTFILES_NOT_SAME_OBJECT' (RunCase $d)

# N1 empty table body
$d = Prep 'N1_empty_table'
$tbl = Join-Path $d 'G6-ACCEPTANCE-TABLE.md'
[System.IO.File]::WriteAllText($tbl, "# empty`n`n| ID | A | B | BEFORE | AFTER | ML | eq | chg | NC | ln |`n|---|---|---|---|---|---|---|---|---|---|`n", (New-Object System.Text.UTF8Encoding($false)))
Expect 'N1_empty_table' 'ABORT' 'NONVACUOUS_TABLE' (RunCase $d)

# N2 both ML sources replaced by the TL files (same object on both sides)
$d = Prep 'N2_same_object'
Copy-Item (Join-Path $d 'tl_exact0.out.txt') (Join-Path $d 'ml_exact0.out.txt') -Force
Expect 'N2_same_object' 'ABORT' 'OUTFILES_NOT_SAME_OBJECT' (RunCase $d)

# N3 all-zero world: empty .m sources AND empty table (labels 0, rows 0)
$d = Prep 'N3_empty_world'
[System.IO.File]::WriteAllText((Join-Path $d 'tl_exact0.m'), '', (New-Object System.Text.UTF8Encoding($false)))
[System.IO.File]::WriteAllText((Join-Path $d 'fold_probe.m'), '', (New-Object System.Text.UTF8Encoding($false)))
[System.IO.File]::WriteAllText((Join-Path $d 'G6-ACCEPTANCE-TABLE.md'), "# empty`n", (New-Object System.Text.UTF8Encoding($false)))
Expect 'N3_empty_world' 'ABORT' 'NONVACUOUS_SOURCE_LABELS' (RunCase $d)

# N4 one row deliberately corrupted (BEFORE no longer matches the TL .out)
$d = Prep 'N4_value_drift'
$tbl = Join-Path $d 'G6-ACCEPTANCE-TABLE.md'
$txt = [System.IO.File]::ReadAllText($tbl)
$txt = $txt.Replace('| N5 | `(NaN,0)` | `(0,0)` | `(NaN,0)` | `(NaN,0)` | `(NaN,0)` |', '| N5 | `(NaN,0)` | `(0,0)` | `(0,0)` | `(NaN,0)` | `(NaN,0)` |')
[System.IO.File]::WriteAllText($tbl, $txt, (New-Object System.Text.UTF8Encoding($false)))
Expect 'N4_value_drift' 'ABORT' 'ROWFAIL|TL_PROV_N5' (RunCase $d)

if ($fails.Count -gt 0) {
    Write-Output ("NEGTEST_VERDICT=FAIL|FAILED_CASES={0}" -f ($fails -join ','))
    exit 1
}
Write-Output 'NEGTEST_VERDICT=PASS'
exit 0

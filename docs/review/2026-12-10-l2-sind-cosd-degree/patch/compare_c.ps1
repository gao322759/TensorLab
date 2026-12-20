param(
    [string]$CFile = '',
    [string]$MlFile = '',
    [string]$OutBody = '',
    [string]$Rule = 'rel'
)
$ErrorActionPreference = 'Stop'
$inv = [System.Globalization.CultureInfo]::InvariantCulture

# All paths derived from $PSScriptRoot so this file stays pure ASCII
# (PowerShell 5.1 reads BOM-less .ps1 as ANSI and would mangle CJK literals).
$here = $PSScriptRoot
$repo = (Resolve-Path (Join-Path $here '..\..\..\..')).Path
if ($CFile -eq '')   { $CFile   = Join-Path $here 'out-c-rust.txt' }
if ($MlFile -eq '')  { $MlFile  = Join-Path $repo 'docs\review\2026-12-10-l2-sind-cosd-degree\raw\ml-deg_grid.stdout.bin' }
if ($OutBody -eq '') { $OutBody = Join-Path $here 'predict-C-offline.body.md' }

function Parse-Lines($path) {
    $txt = [System.Text.Encoding]::UTF8.GetString([System.IO.File]::ReadAllBytes($path))
    $map = @{}
    $order = New-Object System.Collections.Generic.List[string]
    foreach ($ln in ($txt -split "`r?`n")) {
        if ($ln -match '^(p\d\d)\s+(\S+) \| (\S+) \| (\S+) \| (\S+)$') {
            $k = $matches[1]
            $map[$k] = @{ s = $matches[2]; sinv = $matches[3]; c = $matches[4]; cinv = $matches[5] }
            $order.Add($k)
        }
    }
    return @{ map = $map; order = $order }
}

function ToD($t) {
    if ($t -eq 'Inf') { return [double]::PositiveInfinity }
    if ($t -eq '-Inf') { return [double]::NegativeInfinity }
    if ($t -eq 'NaN') { return [double]::NaN }
    if ($t -eq '-0') { return -0.0 }
    return [double]::Parse($t, $inv)
}

function SignOf($d) {
    if ([double]::IsNaN($d)) { return 2 }
    if ($d -lt 0) { return -1 }
    if ($d -gt 0) { return 1 }
    if ([System.BitConverter]::DoubleToInt64Bits($d) -lt 0) { return 0 }
    return 1
}

$tol = 1e-9
$c = Parse-Lines $CFile
$m = Parse-Lines $MlFile
$lines = New-Object System.Collections.Generic.List[string]
$lines.Add('| pt | col | offline C reimpl | R2026a truth | abs | rel | verdict |')
$lines.Add('|---|---|---|---|---|---|---|')
$ok = 0; $bad = 0
$fails = New-Object System.Collections.Generic.List[string]
foreach ($k in $m.order) {
    if (-not $c.map.ContainsKey($k)) { $lines.Add("| $k | - | MISSING | - | - | - | FAIL |"); $bad++; $fails.Add("$k MISSING"); continue }
    foreach ($f in @('s', 'c')) {
        $a = ToD $c.map[$k][$f]; $b = ToD $m.map[$k][$f]
        $verdict = 'OK'; $absS = '0'; $relS = '0'
        if ([double]::IsNaN($a) -or [double]::IsNaN($b)) {
            if (-not ([double]::IsNaN($a) -and [double]::IsNaN($b))) { $verdict = 'FAIL'; $absS = 'NaN'; $relS = 'NaN' }
        } elseif ([double]::IsInfinity($a) -or [double]::IsInfinity($b)) {
            if ((SignOf $a) -ne (SignOf $b)) { $verdict = 'FAIL'; $absS = 'Inf'; $relS = 'Inf' }
        } elseif ($a -eq 0.0 -and $b -eq 0.0) {
            if ((SignOf $a) -ne (SignOf $b)) { $verdict = 'FAIL-zero'; $absS = '0'; $relS = '0' }
        } else {
            $abs = [math]::Abs($a - $b)
            $den = [math]::Max([math]::Abs($b), [double]::Epsilon)
            $rel = $abs / $den
            if ($Rule -eq 'absrel') {
                if (-not ($abs -le $tol -or $rel -le $tol)) { $verdict = 'FAIL' }
            } else {
                # rel-priority: the ruler used by compare-tl-vs-ml.md (delivered baseline)
                if (-not ($rel -le $tol)) { $verdict = 'FAIL' }
            }
            $absS = $abs.ToString('G6', $inv); $relS = $rel.ToString('G6', $inv)
        }
        if ($verdict -eq 'OK') { $ok++ } else { $bad++; $fails.Add("$k/$f") }
        $lines.Add("| $k | $f | $($c.map[$k][$f]) | $($m.map[$k][$f]) | $absS | $relS | $verdict |")
    }
}
[System.IO.File]::WriteAllLines($OutBody, $lines, (New-Object System.Text.UTF8Encoding($false)))
"ML_FILE=$MlFile"
"C_FILE=$CFile"
"OK=$ok FAIL=$bad"
if ($bad -gt 0) { 'FAILS: ' + ($fails -join ' , ') }
"BODY=$OutBody"

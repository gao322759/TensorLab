$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$tlFile = Join-Path $root 'out-tl-shim\shim_probe.stdout.bin'
$mlFile = Join-Path $root 'out-ml\shim_probe.stdout.bin'
$outMd  = Join-Path $root 'compare-shim-tl-vs-ml.md'
$CI = [System.Globalization.CultureInfo]::InvariantCulture

function Parse-Probe($path) {
    $txt = [System.Text.Encoding]::UTF8.GetString([System.IO.File]::ReadAllBytes($path))
    $map = @{}
    $order = New-Object System.Collections.Generic.List[string]
    foreach ($ln in ($txt -split "`r?`n")) {
        if ($ln -notmatch '^([A-Z]\d+)\s+(.*)$') { continue }
        $key = $matches[1]
        $rest = $matches[2]
        $fields = @{}
        foreach ($part in ($rest -split '\s{2,}')) {
            $pp = $part -split '=', 2
            if ($pp.Count -eq 2) { $fields[$pp[0].Trim()] = $pp[1].Trim() }
        }
        $map[$key] = $fields
        if (-not $order.Contains($key)) { $order.Add($key) }
    }
    return @{ map = $map; order = $order }
}

function ToD($t) {
    if ($t -eq 'Inf') { return [double]::PositiveInfinity }
    if ($t -eq '-Inf') { return [double]::NegativeInfinity }
    if ($t -eq 'NaN') { return [double]::NaN }
    return [double]::Parse($t, $CI)
}
function FmtD($v) {
    if ([double]::IsPositiveInfinity($v)) { return 'Inf' }
    if ([double]::IsNegativeInfinity($v)) { return '-Inf' }
    if ([double]::IsNaN($v)) { return 'NaN' }
    if ($v -eq 0.0) { if (([BitConverter]::DoubleToInt64Bits([double]$v) -lt 0)) { return '-0' } else { return '0' } }
    return $v.ToString('G17', $CI)
}
function SignOfZero($t) {
    if ($t -eq 'Inf') { return 1 }
    if ($t -eq '-Inf') { return -1 }
    if ($t -eq '-0') { return -1 }
    if ($t -eq '0') { return 1 }
    return 0
}

$tl = Parse-Probe $tlFile
$ml = Parse-Probe $mlFile
$lines = New-Object System.Collections.Generic.List[string]
$lines.Add('| key | field | TL (frozen base, shim active) | ML R2026a (builtin) | abs | rel | verdict |')
$lines.Add('|---|---|---|---|---|---|---|')
$ok = 0; $bad = 0
foreach ($key in $ml.order) {
    if (-not $tl.map.ContainsKey($key)) { $lines.Add("| $key | - | MISSING IN TL | - | - | - | FAIL |"); $bad++; continue }
    foreach ($field in $ml.map[$key].Keys) {
        $mRaw = $ml.map[$key][$field]
        if (-not $tl.map[$key].ContainsKey($field)) { continue }
        $tRaw = $tl.map[$key][$field]
        if ($field -eq 'x') {
            $lines.Add("| $key | x | $tRaw | $mRaw | - | - | (input echo) |")
            continue
        }
        $a = ToD $tRaw; $b = ToD $mRaw
        $verdict = 'OK'; $absS = '0'; $relS = '0'
        if ([double]::IsNaN($a) -or [double]::IsNaN($b)) {
            if ([double]::IsNaN($a) -and [double]::IsNaN($b)) { $verdict = 'OK' } else { $verdict = 'FAIL'; $absS = 'NaN'; $relS = 'NaN' }
        } elseif ($b -eq 0.0) {
            if (-not ($a -eq 0.0)) { $verdict = 'FAIL'; $absS = (FmtD ([math]::Abs($a))); $relS = 'inf' }
            elseif ((SignOfZero $tRaw) -ne (SignOfZero $mRaw)) { $verdict = 'FAIL-zero-sign'; $absS = '0'; $relS = '0' }
            else { $verdict = 'OK-zero-sign' }
        } elseif ([double]::IsInfinity($b)) {
            if ($a -eq $b) { $verdict = 'OK' } else { $verdict = 'FAIL'; $absS = 'Inf'; $relS = 'Inf' }
        } else {
            $abs = [math]::Abs($a - $b)
            $rel = $abs / [math]::Abs($b)
            $absS = FmtD $abs
            $relS = FmtD $rel
            if ($rel -gt 1e-9) { $verdict = 'FAIL' }
        }
        if ($verdict -like 'OK*') { $ok++ } else { $bad++ }
        $lines.Add("| $key | $field | $tRaw | $mRaw | $absS | $relS | $verdict |")
    }
}
"SHIM_CELLS_OK=$ok FAIL=$bad"
$lines.Add('')
$lines.Add(("summary: OK={0} FAIL={1} (tol 1e-9 relative; exact zeros compared by sign)" -f $ok, $bad))
[System.IO.File]::WriteAllLines($outMd, $lines, (New-Object System.Text.UTF8Encoding($false)))
($lines -join "`n")
"WROTE=$outMd"

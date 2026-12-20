$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$tlFile = Join-Path $root 'out-tl\deg_grid.stdout.bin'
$mlFile = Join-Path $root 'out-ml\deg_grid.stdout.bin'
$outMd  = Join-Path $root 'compare-tl-vs-ml.md'

function Parse-Lines($path) {
    $txt = [System.Text.Encoding]::UTF8.GetString([System.IO.File]::ReadAllBytes($path))
    $map = @{}
    foreach ($ln in ($txt -split "`r?`n")) {
        if ($ln -match '^p(\d\d)\s+(\S+) \| (\S+) \| (\S+) \| (\S+)$') {
            $map['p' + $matches[1]] = @{
                s = $matches[2]; sinv = $matches[3]; c = $matches[4]; cinv = $matches[5]
            }
        }
    }
    return $map
}

function ToD($t) {
    if ($t -eq 'Inf') { return [double]::PositiveInfinity }
    if ($t -eq '-Inf') { return [double]::NegativeInfinity }
    if ($t -eq 'NaN') { return [double]::NaN }
    return [double]::Parse($t, [System.Globalization.CultureInfo]::InvariantCulture)
}

function FmtD($v) {
    if ([double]::IsPositiveInfinity($v)) { return 'Inf' }
    if ([double]::IsNegativeInfinity($v)) { return '-Inf' }
    if ([double]::IsNaN($v)) { return 'NaN' }
    return $v.ToString('G17', [System.Globalization.CultureInfo]::InvariantCulture)
}

function Judge($tlRaw, $tlInv, $mlRaw, $mlInv) {
    $a = ToD $tlRaw; $b = ToD $mlRaw
    $ai = ToD $tlInv; $bi = ToD $mlInv
    if ([double]::IsNaN($a) -and [double]::IsNaN($b)) { return @('NaN', 'NaN', 'OK') }
    if ([double]::IsNaN($a) -or [double]::IsNaN($b)) { return @('NaN', 'NaN', 'FAIL') }
    if ($b -eq 0.0) {
        $signOk = ([double]::IsPositiveInfinity($ai) -and [double]::IsPositiveInfinity($bi)) -or ([double]::IsNegativeInfinity($ai) -and [double]::IsNegativeInfinity($bi))
        if ($a -eq 0.0 -and $signOk) { return @('0', '0', 'OK-zero-sign') }
        return @('0', '0', 'FAIL-zero')
    }
    if ([double]::IsInfinity($b)) {
        if ($a -eq $b) { return @('Inf', 'Inf', 'OK') } else { return @('Inf', 'Inf', 'FAIL') }
    }
    $abs = [math]::Abs($a - $b)
    $rel = $abs / [math]::Abs($b)
    $verdict = 'OK'
    if ($rel -gt 1e-9) { $verdict = 'FAIL' }
    return @((FmtD $abs), (FmtD $rel), $verdict)
}

$tl = Parse-Lines $tlFile
$ml = Parse-Lines $mlFile
"TL_POINTS=$($tl.Count) ML_POINTS=$($ml.Count)"
if ($tl.Count -ne 42 -or $ml.Count -ne 42) { throw 'point count mismatch' }

$lines = New-Object System.Collections.Generic.List[string]
$lines.Add('| id | f | TL | ML (R2026a) | abs | rel | verdict |')
$lines.Add('|---|---|---|---|---|---|---|')
$failS = 0; $failC = 0; $okS = 0; $okC = 0
$ids = $tl.Keys | Sort-Object
foreach ($id in $ids) {
    $t = $tl[$id]; $m = $ml[$id]
    if (-not $ml.ContainsKey($id)) { throw ('missing ml point ' + $id) }
    $rs = Judge $t.s $t.sinv $m.s $m.sinv
    $rc = Judge $t.c $t.cinv $m.c $m.cinv
    $lines.Add(('| {0} | sind | {1} | {2} | {3} | {4} | {5} |' -f $id, $t.s, $m.s, $rs[0], $rs[1], $rs[2]))
    $lines.Add(('| {0} | cosd | {1} | {2} | {3} | {4} | {5} |' -f $id, $t.c, $m.c, $rc[0], $rc[1], $rc[2]))
    if ($rs[2] -eq 'OK' -or $rs[2] -eq 'OK-zero-sign') { $okS++ } else { $failS++ }
    if ($rc[2] -eq 'OK' -or $rc[2] -eq 'OK-zero-sign') { $okC++ } else { $failC++ }
}
"TL_VS_ML_SIND_OK=$okS FAIL=$failS"
"TL_VS_ML_COSD_OK=$okC FAIL=$failC"
$lines.Add('')
$lines.Add(('summary: sind OK={0} FAIL={1}; cosd OK={2} FAIL={3}; tol=1e-9 relative, zero compared by sign via 1/y' -f $okS, $failS, $okC, $failC))
[System.IO.File]::WriteAllLines($outMd, $lines, (New-Object System.Text.UTF8Encoding($false)))
$md = $lines -join "`n"
$md
"WROTE=$outMd"
"TAKEN_AT=$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss.fff')"

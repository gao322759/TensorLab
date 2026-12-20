$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$mlFile = Join-Path $root 'out-ml\deg_grid.stdout.bin'
$tsv    = Join-Path $root 'grid.tsv'
$outMd  = Join-Path $root 'predict-after-fix.md'

$DEG_TO_RAD = [math]::PI / 180.0
$CI = [System.Globalization.CultureInfo]::InvariantCulture

function FmtD($v) {
    if ([double]::IsPositiveInfinity($v)) { return 'Inf' }
    if ([double]::IsNegativeInfinity($v)) { return '-Inf' }
    if ([double]::IsNaN($v)) { return 'NaN' }
    return $v.ToString('G17', $CI)
}

# exact degree reduction emulated with fmod (IEEE exact) then wrap to (-180,180]
function Reduce-Deg($x) {
    if ([double]::IsInfinity($x) -or [double]::IsNaN($x)) { return [double]::NaN }
    $w = $x % 360.0          # fmod, exact
    if ($w -lt 0) { $w = $w + 360.0 }
    if ($w -gt 180.0) { $w = $w - 360.0 }
    return $w
}

function Pred-Sind($x) {
    $phi = Reduce-Deg $x
    if ([double]::IsNaN($phi)) { return [double]::NaN }
    if ($phi -eq 0.0 -or $phi -eq 180.0) {
        # sign of the exact zero follows the sign of x (R2026a measured)
        if ([math]::Sign($x) -lt 0 -or ($x -eq 0.0 -and ([BitConverter]::DoubleToInt64Bits([double]$x) -lt 0))) { return -0.0 }
        return 0.0
    }
    if ($phi -eq 90.0) { return 1.0 }
    if ($phi -eq -90.0) { return -1.0 }
    if ($phi -eq 30.0 -or $phi -eq 150.0) { return 0.5 }
    if ($phi -eq -30.0 -or $phi -eq -150.0) { return -0.5 }
    return [math]::Sin($phi * $DEG_TO_RAD)
}

function Pred-Cosd($x) {
    $phi = Reduce-Deg $x
    if ([double]::IsNaN($phi)) { return [double]::NaN }
    if ($phi -eq 0.0) { return 1.0 }
    if ($phi -eq 180.0) { return -1.0 }
    if ($phi -eq 90.0 -or $phi -eq -90.0) { return 0.0 }
    if ($phi -eq 60.0 -or $phi -eq -60.0) { return 0.5 }
    if ($phi -eq 120.0 -or $phi -eq -120.0) { return -0.5 }
    return [math]::Cos($phi * $DEG_TO_RAD)
}

function Inv($v) {
    if ($v -eq 0.0) { if (([BitConverter]::DoubleToInt64Bits([double]$v) -lt 0)) { return [double]::NegativeInfinity } else { return [double]::PositiveInfinity } }
    if ([double]::IsNaN($v)) { return [double]::NaN }
    return 1.0 / $v
}

function ToD($t) {
    if ($t -eq 'Inf') { return [double]::PositiveInfinity }
    if ($t -eq '-Inf') { return [double]::NegativeInfinity }
    if ($t -eq 'NaN') { return [double]::NaN }
    return [double]::Parse($t, $CI)
}

function Judge($pad, $pdinv, $mlRaw, $mlInv) {
    $a = $pad; $b = ToD $mlRaw; $ai = $pdinv; $bi = ToD $mlInv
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
    $v = 'OK'
    if ($rel -gt 1e-9) { $v = 'FAIL' }
    return @((FmtD $abs), (FmtD $rel), $v)
}

$ml = @{}
$txt = [System.Text.Encoding]::UTF8.GetString([System.IO.File]::ReadAllBytes($mlFile))
foreach ($ln in ($txt -split "`r?`n")) {
    if ($ln -match '^p(\d\d)\s+(\S+) \| (\S+) \| (\S+) \| (\S+)$') {
        $ml['p' + $matches[1]] = @{ s = $matches[2]; sinv = $matches[3]; c = $matches[4]; cinv = $matches[5] }
    }
}

$lines = New-Object System.Collections.Generic.List[string]
$lines.Add('| id | x (literal) | f | predicted-after-fix | ML (R2026a) | abs | rel | verdict |')
$lines.Add('|---|---|---|---|---|---|---|---|')
$okS = 0; $failS = 0; $okC = 0; $failC = 0
foreach ($ln in [System.IO.File]::ReadAllLines($tsv)) {
    if ($ln.Trim() -eq '') { continue }
    $p = $ln -split "`t"
    $id = 'p' + $p[0].Trim()
    $lit = $p[1].Trim()
    $x = [double]::Parse($lit, $CI)
    $ps = Pred-Sind $x; $pc = Pred-Cosd $x
    $rs = Judge $ps (Inv $ps) $ml[$id].s $ml[$id].sinv
    $rc = Judge $pc (Inv $pc) $ml[$id].c $ml[$id].cinv
    $lines.Add(('| {0} | {1} | sind | {2} | {3} | {4} | {5} | {6} |' -f $id, $lit, (FmtD $ps), $ml[$id].s, $rs[0], $rs[1], $rs[2]))
    $lines.Add(('| {0} | {1} | cosd | {2} | {3} | {4} | {5} | {6} |' -f $id, $lit, (FmtD $pc), $ml[$id].c, $rc[0], $rc[1], $rc[2]))
    if ($rs[2] -like 'OK*') { $okS++ } else { $failS++ }
    if ($rc[2] -like 'OK*') { $okC++ } else { $failC++ }
}
"PRED_SIND_OK=$okS FAIL=$failS"
"PRED_COSD_OK=$okC FAIL=$failC"
$lines.Add('')
$lines.Add(('summary: predicted sind OK={0} FAIL={1}; cosd OK={2} FAIL={3}; tol=1e-9 relative' -f $okS, $failS, $okC, $failC))
[System.IO.File]::WriteAllLines($outMd, $lines, (New-Object System.Text.UTF8Encoding($false)))
($lines -join "`n")
"WROTE=$outMd"

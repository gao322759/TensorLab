$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$mlFile = Join-Path $root 'out-ml\deg_grid.stdout.bin'
$tsv    = Join-Path $root 'grid.tsv'
$outMd  = Join-Path $root 'predict-options-A-B.md'
$CI = [System.Globalization.CultureInfo]::InvariantCulture
$DEG_TO_RAD = [math]::PI / 180.0

function IsNeg($v) { return ([BitConverter]::DoubleToInt64Bits([double]$v) -lt 0) }

function FmtD($v) {
    $v = [double]$v
    if ([double]::IsPositiveInfinity($v)) { return 'Inf' }
    if ([double]::IsNegativeInfinity($v)) { return '-Inf' }
    if ([double]::IsNaN($v)) { return 'NaN' }
    if ($v -eq 0.0) { if (IsNeg $v) { return '-0' } else { return '0' } }
    return $v.ToString('G17', $CI)
}

function Reduce-Deg($x) {
    if ([double]::IsInfinity($x) -or [double]::IsNaN($x)) { return [double]::NaN }
    $w = $x % 360.0
    if ($w -lt 0.0) { $w = $w + 360.0 }
    if ($w -gt 180.0) { $w = $w - 360.0 }
    return $w
}

function Inv($v) {
    $v = [double]$v
    if ([double]::IsNaN($v)) { return [double]::NaN }
    if ($v -eq 0.0) { if (IsNeg $v) { return [double]::NegativeInfinity } else { return [double]::PositiveInfinity } }
    return 1.0 / $v
}

# ---- option A: exact mod-360 reduction, then trig on the reduced angle ----
function SnapSind($phi) {
    if ($phi -eq 0.0 -or $phi -eq 180.0) { return 'ZERO' }
    if ($phi -eq 90.0) { return 1.0 }
    if ($phi -eq -90.0) { return -1.0 }
    if ($phi -eq 30.0 -or $phi -eq 150.0) { return 0.5 }
    if ($phi -eq -30.0 -or $phi -eq -150.0) { return -0.5 }
    return $null
}
function SnapCosd($phi) {
    if ($phi -eq 0.0) { return 1.0 }
    if ($phi -eq 180.0) { return -1.0 }
    if ($phi -eq 90.0 -or $phi -eq -90.0) { return 'ZERO' }
    if ($phi -eq 60.0 -or $phi -eq -60.0) { return 0.5 }
    if ($phi -eq 120.0 -or $phi -eq -120.0) { return -0.5 }
    return $null
}
function ZeroLikeX($x) { if (IsNeg $x) { return -0.0 } else { return 0.0 } }

function PredA($x, $which) {
    $phi = Reduce-Deg $x
    if ([double]::IsNaN($phi)) { return [double]::NaN }
    if ($which -eq 's') {
        $s = SnapSind $phi
        if ($s -eq 'ZERO') { return (ZeroLikeX $x) }
        if ($null -ne $s) { return [double]$s }
        return [math]::Sin($phi * $DEG_TO_RAD)
    } else {
        $c = SnapCosd $phi
        if ($c -eq 'ZERO') { return 0.0 }
        if ($null -ne $c) { return [double]$c }
        return [math]::Cos($phi * $DEG_TO_RAD)
    }
}

# ---- option B: exact mod-360 reduction, quadrant reduction with 45-degree
#      complement in the fallback (keeps the same snap table) ----
function PredB($x, $which) {
    $phi = Reduce-Deg $x
    if ([double]::IsNaN($phi)) { return [double]::NaN }
    if ($which -eq 's') {
        $s = SnapSind $phi
        if ($s -eq 'ZERO') { return (ZeroLikeX $x) }
        if ($null -ne $s) { return [double]$s }
    } else {
        $c = SnapCosd $phi
        if ($c -eq 'ZERO') { return 0.0 }
        if ($null -ne $c) { return [double]$c }
    }
    # r in [0,360)
    $r = $x % 360.0
    if ($r -lt 0.0) { $r = $r + 360.0 }
    $q = [math]::Truncate($r / 90.0)
    $a = $r - $q * 90.0          # fmod, exact
    if ($a -lt 0.0 -or $a -ge 90.0) { $a = $r % 90.0 }
    $useComp = $false
    if ($a -gt 45.0) { $a = 90.0 - $a; $useComp = $true }   # exact by Sterbenz
    $sa = [math]::Sin($a * $DEG_TO_RAD)
    $ca = [math]::Cos($a * $DEG_TO_RAD)
    # sinf / cosf of a (a in [0,45]) with complement swap
    if ($useComp) { $sinA = $ca; $cosA = $sa } else { $sinA = $sa; $cosA = $ca }
    if ($which -eq 's') {
        if ([int]$q -eq 0) { return $sinA }
        if ([int]$q -eq 1) { return $cosA }
        if ([int]$q -eq 2) { return -$sinA }
        return -$cosA
    } else {
        if ([int]$q -eq 0) { return $cosA }
        if ([int]$q -eq 1) { return -$sinA }
        if ([int]$q -eq 2) { return -$cosA }
        return $sinA
    }
    throw 'unreachable'
}

# ---- option C: option B plus |x| reduction with parity (sind odd, cosd even) ----
function PredC($x, $which) {
    $ax = [math]::Abs($x)
    $neg = IsNeg $x
    $phi = Reduce-Deg $ax
    if ([double]::IsNaN($phi)) { return [double]::NaN }
    if ($which -eq 's') {
        $s = SnapSind $phi
        if ($s -eq 'ZERO') { if ($neg) { return -0.0 } else { return 0.0 } }
        if ($null -ne $s) { $v = [double]$s; if ($neg) { $v = -$v }; return $v }
    } else {
        $c = SnapCosd $phi
        if ($c -eq 'ZERO') { return 0.0 }
        if ($null -ne $c) { return [double]$c }
    }
    $r = $ax % 360.0
    if ($r -lt 0.0) { $r = $r + 360.0 }
    $q = [math]::Truncate($r / 90.0)
    $a = $r - $q * 90.0
    if ($a -lt 0.0 -or $a -ge 90.0) { $a = $r % 90.0 }
    $useComp = $false
    if ($a -gt 45.0) { $a = 90.0 - $a; $useComp = $true }
    $sa = [math]::Sin($a * $DEG_TO_RAD)
    $ca = [math]::Cos($a * $DEG_TO_RAD)
    if ($useComp) { $sinA = $ca; $cosA = $sa } else { $sinA = $sa; $cosA = $ca }
    if ($which -eq 's') {
        $v = $sinA
        if ([int]$q -eq 1) { $v = $cosA } elseif ([int]$q -eq 2) { $v = -$sinA } elseif ([int]$q -eq 3) { $v = -$cosA }
        if ($neg) { $v = -$v }
        return $v
    } else {
        $w = $cosA
        if ([int]$q -eq 1) { $w = -$sinA } elseif ([int]$q -eq 2) { $w = -$cosA } elseif ([int]$q -eq 3) { $w = $sinA }
        return $w
    }
}
function ToD($t) {
    if ($t -eq 'Inf') { return [double]::PositiveInfinity }
    if ($t -eq '-Inf') { return [double]::NegativeInfinity }
    if ($t -eq 'NaN') { return [double]::NaN }
    return [double]::Parse($t, $CI)
}

function Judge($pad, $mlRaw, $mlInv) {
    $a = [double]$pad; $b = ToD $mlRaw; $bi = ToD $mlInv
    $ai = Inv $a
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
$lines.Add('| id | x literal | f | ML (R2026a) | A: mod360 pred | A rel | A | B: quadrant pred | B rel | B | C: abs+quadrant pred | C rel | C |')
$lines.Add('|---|---|---|---|---|---|---|---|---|---|---|---|---|')
$okA = 0; $badA = 0; $okB = 0; $badB = 0; $okC = 0; $badC = 0
foreach ($ln in [System.IO.File]::ReadAllLines($tsv)) {
    if ($ln.Trim() -eq '') { continue }
    $p = $ln -split "`t"
    $id = 'p' + $p[0].Trim()
    $lit = $p[1].Trim()
    $x = [double]::Parse($lit, $CI)
    if ($lit.StartsWith('-') -and $x -eq 0.0) { $x = -0.0 }
    foreach ($f in 's', 'c') {
        $mlRaw = if ($f -eq 's') { $ml[$id].s } else { $ml[$id].c }
        $mlInv = if ($f -eq 's') { $ml[$id].sinv } else { $ml[$id].cinv }
        $pa = PredA $x $f
        $pb = PredB $x $f
        $ra = Judge $pa $mlRaw $mlInv
        $rb = Judge $pb $mlRaw $mlInv
        $pc = PredC $x $f
        $rc = Judge $pc $mlRaw $mlInv
        if ($ra[2] -like 'OK*') { $okA++ } else { $badA++ }
        if ($rb[2] -like 'OK*') { $okB++ } else { $badB++ }
        if ($rc[2] -like 'OK*') { $okC++ } else { $badC++ }
        $fname = if ($f -eq 's') { 'sind' } else { 'cosd' }
        $lines.Add(('| {0} | {1} | {2} | {3} | {4} | {5} | {6} | {7} | {8} | {9} | {10} | {11} | {12} |' -f $id, $lit, $fname, $mlRaw, (FmtD $pa), $ra[1], $ra[2], (FmtD $pb), $rb[1], $rb[2], (FmtD $pc), $rc[1], $rc[2]))
    }
}
"OPTION_A_OK=$okA FAIL=$badA"
"OPTION_C_OK=$okC FAIL=$badC"
"OPTION_B_OK=$okB FAIL=$badB"
$lines.Add('')
$lines.Add(('summary: 84 cells (42 points x 2 functions). A(mod360 only): OK={0} FAIL={1}. B(mod360 + quadrant/45deg complement): OK={2} FAIL={3}. tol=1e-9 relative; exact zeros compared by sign through 1/y.' -f $okA, $badA, $okB, $badB))
[System.IO.File]::WriteAllLines($outMd, $lines, (New-Object System.Text.UTF8Encoding($false)))
($lines -join "`n")
"WROTE=$outMd"

$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$CI = [System.Globalization.CultureInfo]::InvariantCulture
$DEG_TO_RAD = [math]::PI / 180.0
$mlFile = Join-Path $root 'out-ml\shim_probe.stdout.bin'
$outMd  = Join-Path $root 'shim-after-fix-prediction.md'

function IsNeg($v) { return ([BitConverter]::DoubleToInt64Bits([double]$v) -lt 0) }
function FmtD($v) {
    $v = [double]$v
    if ([double]::IsPositiveInfinity($v)) { return 'Inf' }
    if ([double]::IsNegativeInfinity($v)) { return '-Inf' }
    if ([double]::IsNaN($v)) { return 'NaN' }
    if ($v -eq 0.0) { if (IsNeg $v) { return '-0' } else { return '0' } }
    return $v.ToString('G17', $CI)
}
function Fmod-Euc($x) { $w = $x % 360.0; if ($w -lt 0.0) { $w = $w + 360.0 }; return $w }

function K-Sin($x) {
    $ax = [math]::Abs($x); $neg = IsNeg $x
    $r = Fmod-Euc $ax
    $q = [math]::Truncate($r / 90.0); $a = $r - $q * 90.0
    if ($a -lt 0.0 -or $a -ge 90.0) { $a = $r % 90.0 }
    if ($a -eq 0.0) {
        if ([int]$q -eq 0 -or [int]$q -eq 2) { if ($neg) { return -0.0 } else { return 0.0 } }
        if ([int]$q -eq 1) { if ($neg) { return -1.0 } else { return 1.0 } }
        if ($neg) { return 1.0 } else { return -1.0 }
    }
    if ($a -eq 30.0) { $s = 0.5; $c = [math]::Sqrt(3.0) / 2.0 }
    elseif ($a -eq 60.0) { $s = [math]::Sqrt(3.0) / 2.0; $c = 0.5 }
    else {
        $useComp = $false
        if ($a -gt 45.0) { $a = 90.0 - $a; $useComp = $true }
        $sa = [math]::Sin($a * $DEG_TO_RAD); $ca = [math]::Cos($a * $DEG_TO_RAD)
        if ($useComp) { $s = $ca; $c = $sa } else { $s = $sa; $c = $ca }
    }
    $v = $s
    if ([int]$q -eq 1) { $v = $c } elseif ([int]$q -eq 2) { $v = -$s } elseif ([int]$q -eq 3) { $v = -$c }
    if ($neg) { $v = -$v }
    return $v
}
function K-Cos($x) {
    $ax = [math]::Abs($x)
    $r = Fmod-Euc $ax
    $q = [math]::Truncate($r / 90.0); $a = $r - $q * 90.0
    if ($a -lt 0.0 -or $a -ge 90.0) { $a = $r % 90.0 }
    if ($a -eq 0.0) {
        if ([int]$q -eq 0) { return 1.0 } elseif ([int]$q -eq 1) { return 0.0 } elseif ([int]$q -eq 2) { return -1.0 } else { return 0.0 }
    }
    if ($a -eq 30.0) { $s = 0.5; $c = [math]::Sqrt(3.0) / 2.0 }
    elseif ($a -eq 60.0) { $s = [math]::Sqrt(3.0) / 2.0; $c = 0.5 }
    else {
        $useComp = $false
        if ($a -gt 45.0) { $a = 90.0 - $a; $useComp = $true }
        $sa = [math]::Sin($a * $DEG_TO_RAD); $ca = [math]::Cos($a * $DEG_TO_RAD)
        if ($useComp) { $s = $ca; $c = $sa } else { $s = $sa; $c = $ca }
    }
    $v = $c
    if ([int]$q -eq 1) { $v = -$s } elseif ([int]$q -eq 2) { $v = -$c } elseif ([int]$q -eq 3) { $v = $s }
    return $v
}

# --- shim logic ported verbatim (kernel = fixed sin/cos) ---
function Shim-Secd($x) {
    if (-not ($x -eq $x)) { return [double]::NaN }
    $m = $x % 360.0
    return (1.0 / (K-Cos $m))
}
function Shim-Cscd($x) {
    if (-not ($x -eq $x)) { return [double]::NaN }
    if (($x % 180.0) -eq 0.0) {
        if ((IsNeg $x)) { return [double]::NegativeInfinity } else { return [double]::PositiveInfinity }
    }
    $r = $x % 360.0
    if ($r -lt 0.0) { $r = $r + 360.0 }
    $s = 1.0
    if ($r -gt 180.0) { $r = 360.0 - $r; $s = -1.0 }
    if ($r -gt 90.0) { $r = 180.0 - $r }
    return ($s / (K-Sin $r))
}
function Shim-Cotd($x) {
    if (-not ($x -eq $x)) { return [double]::NaN }
    $r = $x % 180.0
    if ($r -lt 0.0) { $r = $r + 180.0 }
    if ($r -eq 0.0) {
        $c = K-Cos $x
        if ((IsNeg $x)) { return (-$c / 0.0) } else { return ($c / 0.0) }
    }
    $s = 1.0
    if ($r -gt 90.0) { $r = 180.0 - $r; $s = -1.0 }
    return ($s * (K-Cos $r) / (K-Sin $r))
}
function ToD($t) {
    if ($t -eq 'Inf') { return [double]::PositiveInfinity }
    if ($t -eq '-Inf') { return [double]::NegativeInfinity }
    if ($t -eq 'NaN') { return [double]::NaN }
    return [double]::Parse($t, $CI)
}

# parse ML probe
$ml = @{}
$txt = [System.Text.Encoding]::UTF8.GetString([System.IO.File]::ReadAllBytes($mlFile))
$order = New-Object System.Collections.Generic.List[string]
foreach ($ln in ($txt -split "`r?`n")) {
    if ($ln -notmatch '^([A-Z]\d+)\s+(.*)$') { continue }
    $key = $matches[1]; $rest = $matches[2]
    $fields = @{}
    foreach ($part in ($rest -split '\s{2,}')) {
        $pp = $part -split '=', 2
        if ($pp.Count -eq 2) { $fields[$pp[0].Trim()] = $pp[1].Trim() }
    }
    $ml[$key] = $fields
    $order.Add($key)
}

function V($pad, $mlRaw) {
    $a = [double]$pad; $b = ToD $mlRaw
    if ([double]::IsNaN($a) -and [double]::IsNaN($b)) { return 'OK(NaN)' }
    if ($b -eq 0.0) {
        if (-not ($a -eq 0.0)) { return 'FAIL' }
        if ($mlRaw -eq '-0') { if (IsNeg $a) { return 'OK(-0)' } else { return 'FAIL-sign' } }
        if (IsNeg $a) { return 'FAIL-sign' } else { return 'OK(+0)' }
    }
    if ([double]::IsInfinity($b)) { if ($a -eq $b) { return 'OK' } else { return 'FAIL' } }
    if ([double]::IsNaN($a)) { return 'FAIL' }
    $rel = [math]::Abs($a - $b) / [math]::Abs($b)
    if ($rel -le 1e-9) { return 'OK' } else { return ('FAIL rel=' + (FmtD $rel)) }
}

$lines = New-Object System.Collections.Generic.List[string]
$lines.Add('| point | x | func | ML R2026a | now: shim on frozen base | A) shim removed, kernel=A(mod360) | C) shim removed, kernel=C(abs+quadrant) | C) shim kept, kernel=C |')
$lines.Add('|---|---|---|---|---|---|---|---|')

foreach ($key in $order) {
    $f = $ml[$key]
    if (-not $f.ContainsKey('x')) { continue }
    $x = [double]::Parse($f['x'], $CI)
    if ($f['x'].StartsWith('-') -and $x -eq 0.0) { $x = -0.0 }
    $xe = $f['x']
    foreach ($fn in @('secd', 'cscd', 'cotd')) {
        if (-not $f.ContainsKey($fn)) { continue }
        $mlRaw = $f[$fn]
        # now: measured TL value (frozen base)
        # A: remove shim, kernel = mod360-only (option A) -> replicate option A kernel
        $cA = $null; $sA = $null
        # option A kernel: snap table on reduced phi, else trig on phi
        $phi = $x % 360.0; if ($phi -lt 0.0) { $phi = $phi + 360.0 }; if ($phi -gt 180.0) { $phi = $phi - 360.0 }
        if ($phi -eq 0.0) { $cA = 1.0; $sA = if (IsNeg $x) { -0.0 } else { 0.0 } }
        elseif ($phi -eq 180.0) { $cA = -1.0; $sA = if (IsNeg $x) { -0.0 } else { 0.0 } }
        elseif ($phi -eq 90.0 -or $phi -eq -90.0) { $cA = 0.0; $sA = if ($phi -eq 90.0) { 1.0 } else { -1.0 } }
        elseif ($phi -eq 60.0 -or $phi -eq -60.0) { $cA = 0.5; $sA = if ($phi -eq 60.0) { [math]::Sqrt(3.0) / 2.0 } else { -[math]::Sqrt(3.0) / 2.0 } }
        elseif ($phi -eq 120.0 -or $phi -eq -120.0) { $cA = -0.5; $sA = if ($phi -eq 120.0) { [math]::Sqrt(3.0) / 2.0 } else { -[math]::Sqrt(3.0) / 2.0 } }
        elseif ($phi -eq 30.0 -or $phi -eq 150.0) { $cA = if ($phi -eq 30.0) { [math]::Sqrt(3.0) / 2.0 } else { -[math]::Sqrt(3.0) / 2.0 }; $sA = 0.5 }
        elseif ($phi -eq -30.0 -or $phi -eq -150.0) { $cA = if ($phi -eq -30.0) { [math]::Sqrt(3.0) / 2.0 } else { -[math]::Sqrt(3.0) / 2.0 }; $sA = -0.5 }
        else { $cA = [math]::Cos($phi * $DEG_TO_RAD); $sA = [math]::Sin($phi * $DEG_TO_RAD) }
        $cC = K-Cos $x; $sC = K-Sin $x
        switch ($fn) {
            'secd' {
                $nowRaw = $f[$fn]
                $aA = 1.0 / $cA
                $aC = 1.0 / $cC
                $kC = Shim-Secd $x
            }
            'cscd' {
                $aA = 1.0 / $sA
                $aC = 1.0 / $sC
                $kC = Shim-Cscd $x
            }
            'cotd' {
                $aA = $cA / $sA
                $aC = $cC / $sC
                $kC = Shim-Cotd $x
            }
        }
        $lines.Add(("| {0} | {1} | {2} | {3} | {4} | {5} {6} | {7} {8} | {9} {10} |" -f $key, $xe, $fn, $mlRaw, 'see compare-shim', (FmtD $aA), (V $aA $mlRaw), (FmtD $aC), (V $aC $mlRaw), (FmtD $kC), (V $kC $mlRaw)))
    }
}
[System.IO.File]::WriteAllLines($outMd, $lines, (New-Object System.Text.UTF8Encoding($false)))
($lines -join "`n")
"WROTE=$outMd"

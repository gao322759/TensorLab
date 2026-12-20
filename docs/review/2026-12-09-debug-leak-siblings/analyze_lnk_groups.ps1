# Read-only classification of MSVC unresolved-symbol lines (LNK2019 / LNK2001).
# Purpose: build a comparable signature of a link failure so a later run can be diffed
# against it. ASCII only (PS 5.1 reads .ps1 as ANSI), no target\ access, no build.
#
# Classification rule (stated so the number is reproducible):
#   LNK2019 = "symbol X referenced by function Y"  -> grouped by the crate marker inside Y
#   LNK2001 = "symbol X referenced by many objects" -> grouped by the crate marker inside X
# Crate markers are ASCII substrings of the mangled names; first match in $order wins.
param(
    [Parameter(Mandatory=$true)][string]$Log,
    [string]$Out = '',
    [string]$Label = 'v2'
)
$ErrorActionPreference = 'Stop'
$lines = [System.IO.File]::ReadAllLines($Log)
$order = @('serde_json','serde_core','rustfft','nalgebra','jpeg_decoder','hashbrown',
           'runmat_meshing_size','runmat_meshing_core','num_complex',
           'runmat_runtime','serde')

function Get-Marker([string]$s) {
    foreach ($k in $order) { if ($s.Contains($k)) { return $k } }
    return 'OTHER'
}

# matches either an anon.<32hex>.<n>.llvm.<n> thunk or a mangled symbol name
$symRx = '(?:anon\.[0-9a-f]{32}\.\d+\.llvm\.\d+|_[A-Za-z0-9_.$]+)'

$lnkLines = 0
$n2019 = 0; $n2001 = 0
$byRef2019 = @{}
$bySym2001 = @{}
$symDistinct = @{}
$refDistinct2019 = @{}
$samples = @{}
$otherRefKind = @{}

foreach ($l in $lines) {
    if ($l -notmatch 'LNK2019|LNK2001') { continue }
    $lnkLines++
    $kind = if ($l.Contains('LNK2019')) { '2019' } else { '2001' }
    $idx = $l.IndexOf('LNK' + $kind)
    $tail = $l.Substring($idx)
    $ms = [regex]::Matches($tail, $symRx)
    if ($ms.Count -eq 0) { continue }
    $sym = $ms[0].Value
    if (-not $symDistinct.ContainsKey($sym)) { $symDistinct[$sym] = 0 }
    $symDistinct[$sym]++

    if ($kind -eq '2019') {
        $n2019++
        $ref = ''
        if ($ms.Count -ge 2) { $ref = $ms[$ms.Count - 1].Value }
        $c = Get-Marker $ref
        if (-not $byRef2019.ContainsKey($c)) { $byRef2019[$c] = 0 }
        $byRef2019[$c]++
        if (-not $refDistinct2019.ContainsKey($ref)) { $refDistinct2019[$ref] = 0 }
        $refDistinct2019[$ref]++
        if ($c -eq 'OTHER') {
            $k2 = 'referrer_other'
            if ($ref.Contains('runmat_runtime')) { $k2 = 'referrer_in_runmat_runtime' }
            if (-not $otherRefKind.ContainsKey($k2)) { $otherRefKind[$k2] = 0 }
            $otherRefKind[$k2]++
        }
        if (-not $samples.ContainsKey($c)) { $samples[$c] = New-Object System.Collections.Generic.List[string] }
        if ($samples[$c].Count -lt 3) { $samples[$c].Add($l.Trim()) }
    } else {
        $n2001++
        $c = Get-Marker $sym
        if (-not $bySym2001.ContainsKey($c)) { $bySym2001[$c] = 0 }
        $bySym2001[$c]++
        $ck = 'LNK2001_' + $c
        if (-not $samples.ContainsKey($ck)) { $samples[$ck] = New-Object System.Collections.Generic.List[string] }
        if ($samples[$ck].Count -lt 3) { $samples[$ck].Add($l.Trim()) }
    }
}

$o = New-Object System.Collections.Generic.List[string]
$o.Add('# LNK signature  label=' + $Label)
$o.Add('# log=' + $Log)
$o.Add('# log_bytes=' + (Get-Item -LiteralPath $Log).Length)
$o.Add('# log_mtime=' + (Get-Item -LiteralPath $Log).LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss.fff'))
$o.Add('# lnk_lines=' + $lnkLines + '  LNK2019=' + $n2019 + '  LNK2001=' + $n2001)
$o.Add('# distinct_symbols=' + $symDistinct.Count)
$o.Add('# distinct_referrers_LNK2019=' + $refDistinct2019.Count)
$o.Add('# NOTE: a crate marker is counted from the REFERRER for LNK2019 and from the SYMBOL for LNK2001.')
$o.Add('# NOTE: anon. thunks carry no crate name, so they land in OTHER unless the referrer names one.')
$o.Add('')
$o.Add('== LNK2019 lines grouped by REFERRER crate (line count) ==')
$byRef2019.GetEnumerator() | Sort-Object Value -Descending | ForEach-Object { $o.Add($_.Key + "`t" + $_.Value) }
$o.Add('')
$o.Add('== LNK2001 lines grouped by SYMBOL crate (line count) ==')
$bySym2001.GetEnumerator() | Sort-Object Value -Descending | ForEach-Object { $o.Add($_.Key + "`t" + $_.Value) }
$o.Add('')
$o.Add('== OTHER LNK2019 sub-breakdown ==')
$otherRefKind.GetEnumerator() | Sort-Object Value -Descending | ForEach-Object { $o.Add($_.Key + "`t" + $_.Value) }
$o.Add('')
$o.Add('== top 10 most-repeated distinct symbols (count then symbol) ==')
$symDistinct.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 10 | ForEach-Object { $o.Add([string]$_.Value + "`t" + $_.Key) }
$o.Add('')
$o.Add('== samples (up to 3 raw lines per group) ==')
foreach ($k in ($samples.Keys | Sort-Object)) {
    $o.Add('## ' + $k)
    foreach ($s in $samples[$k]) { $o.Add('   ' + $s) }
}

$text = $o -join "`n"
Write-Output $text
if ($Out -ne '') {
    [System.IO.File]::WriteAllText($Out, $text + "`n", (New-Object System.Text.UTF8Encoding($false)))
    Write-Output ('WROTE=' + $Out)
}

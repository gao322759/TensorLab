# Normalised three-tuple tally (lead_blank / label_gap / trail_blank) for the format compact/loose cells.
# Region normalisation: for MATLAB driver output drop ONE leading newline (the marker line terminator),
# then strip the trailing newline; for tensorlab stdout strip the trailing newline only.
# ASCII only (PS 5.1 reads .ps1 as ANSI).
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$utf8 = New-Object System.Text.UTF8Encoding($false)

function Get-Region([string]$text, [string]$marker) {
    $b = '===BEGIN ' + $marker + '==='
    $e = '===END ' + $marker + '==='
    $i = $text.IndexOf($b)
    if ($i -lt 0) { return $null }
    $start = $i + $b.Length
    $j = $text.IndexOf($e, $start)
    if ($j -lt 0) { return $null }
    return $text.Substring($start, $j - $start)
}

function Tally([string]$tag, [string]$body, [bool]$stripMarkerNewline) {
    $t = $body -replace "`r`n", "`n"
    if ($stripMarkerNewline -and $t.StartsWith("`n")) { $t = $t.Substring(1) }
    if ($t.EndsWith("`n")) { $t = $t.Substring(0, $t.Length - 1) }
    $lines = $t.Split("`n")
    $lead = 0
    while ($lead -lt $lines.Length -and $lines[$lead] -eq '') { $lead++ }
    $gap = 0
    if ($lead -lt $lines.Length) {
        $k = $lead + 1
        while ($k -lt $lines.Length -and $lines[$k] -eq '') { $gap++; $k++ }
    }
    $trail = 0
    $m = $lines.Length - 1
    while ($m -ge 0 -and $lines[$m] -eq '') { $trail++; $m-- }
    $label = ''
    if ($lead -lt $lines.Length) { $label = $lines[$lead] }
    return [pscustomobject]@{ Tag = $tag; Lead = $lead; Gap = $gap; Trail = $trail; Label = $label; Bytes = [System.Text.Encoding]::UTF8.GetByteCount($body) }
}

$cases = @('s01_scalar','s02_mat2','s03_pi','s04_row','s05_tiny','s06_assign','s07_two_blocks')
$modes = @('default','compact','loose')
$rows = New-Object System.Collections.Generic.List[string]
$rows.Add('source' + "`t" + 'case' + "`t" + 'mode' + "`t" + 'lead' + "`t" + 'gap' + "`t" + 'trail' + "`t" + 'label' + "`t" + 'bytes')

foreach ($m in $modes) {
    $t = [System.IO.File]::ReadAllText((Join-Path $here ('MATLAB_fmt_' + $m + '_driver.stdout.bin')))
    foreach ($c in $cases) {
        $r = Get-Region $t $c
        $o = Tally 'matlab' $r $true
        $rows.Add('matlab' + "`t" + $c + "`t" + $m + "`t" + $o.Lead + "`t" + $o.Gap + "`t" + $o.Trail + "`t" + $o.Label + "`t" + $o.Bytes)
    }
}
foreach ($c in $cases) {
    foreach ($m in @('m0','mc','ml')) {
        $p = Join-Path $here ('TL_c6baf980_pre_' + $m + '_' + $c + '.stdout.bin')
        if (-not (Test-Path $p)) { continue }
        $o = Tally 'tl_pre' ([System.IO.File]::ReadAllText($p)) $false
        $rows.Add('tl_c6baf980_pre' + "`t" + $c + "`t" + $m + "`t" + $o.Lead + "`t" + $o.Gap + "`t" + $o.Trail + "`t" + $o.Label)
    }
}
[System.IO.File]::WriteAllLines((Join-Path $here 'fmt_gap_tally_pre.tsv'), $rows, $utf8)

'case                 | matlab loose (L/G/T) | matlab compact (L/G/T) | tl pre m0/mc/ml (L/G/T)'
'---------------------+----------------------+------------------------+-------------------------'
foreach ($c in $cases) {
    $ml = $rows | Where-Object { $_ -like ('matlab' + "`t" + $c + "`tloose*") }
    $mcp = $rows | Where-Object { $_ -like ('matlab' + "`t" + $c + "`tcompact*") }
    $tl = @()
    foreach ($m in @('m0','mc','ml')) { $tl += ($rows | Where-Object { $_ -like ('tl_c6baf980_pre' + "`t" + $c + "`t" + $m + "`t*") }) }
    function Trip([string]$line) { if (-not $line) { return 'n/a' }; $p = $line.Split("`t"); return ($p[3] + '/' + $p[4] + '/' + $p[5]) }
    $tlTrip = @()
    foreach ($x in $tl) { $tlTrip += (Trip $x) }
    ($c.PadRight(20) + ' | ' + (Trip $ml).PadRight(20) + ' | ' + (Trip $mcp).PadRight(22) + ' | ' + ($tlTrip -join ' '))
}

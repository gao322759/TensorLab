# Analyse format compact/loose spacing: extract per-case regions from MATLAB driver stdout
# and from per-cell tensorlab run stdout; report blank-line structure and byte diffs.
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

function Show-Lines([string]$tag, [string]$region) {
    $norm = $region -replace "`r`n", "`n"
    $lines = $norm.Split("`n")
    # last element is '' because region ends right before ===END which follows a newline
    $lead = 0
    while ($lead -lt $lines.Length -and $lines[$lead] -eq '') { $lead++ }
    $trail = 0
    $k = $lines.Length - 1
    while ($k -ge 0 -and $lines[$k] -eq '') { $trail++; $k-- }
    $blankInside = 0
    for ($m = $lead; $m -le $k; $m++) { if ($lines[$m] -eq '') { $blankInside++ } }
    $rendered = @()
    for ($m = 0; $m -lt $lines.Length; $m++) {
        if ($lines[$m] -eq '') { $rendered += '<BLANK>' } else { $rendered += $lines[$m] }
    }
    return [pscustomobject]@{
        Tag = $tag
        Bytes = [System.Text.Encoding]::UTF8.GetByteCount($region)
        LeadBlank = $lead
        TrailBlank = $trail
        BlankInside = $blankInside
        NonBlank = ($lines.Length - $lead - $trail)
        Sha = (& {
            $ms = New-Object System.IO.MemoryStream
            $bytes = [System.Text.Encoding]::UTF8.GetBytes($region)
            $ms.Write($bytes, 0, $bytes.Length)
            $ms.Position = 0
            (Get-FileHash -InputStream $ms -Algorithm SHA256).Hash
        })
        Render = ($rendered -join ' | ')
    }
}

$cases = @('s01_scalar','s02_mat2','s03_pi','s04_row','s05_tiny','s06_assign','s07_two_blocks')
$modes = @('default','compact','loose')
$matlab = @{}
foreach ($m in $modes) {
    $p = Join-Path $here ('MATLAB_fmt_' + $m + '_driver.stdout.bin')
    $matlab[$m] = [System.IO.File]::ReadAllText($p)
}

$rows = New-Object System.Collections.Generic.List[string]
$rows.Add('source' + "`t" + 'case' + "`t" + 'mode' + "`t" + 'bytes' + "`t" + 'lead_blank' + "`t" + 'trail_blank' + "`t" + 'blank_inside' + "`t" + 'nonblank_lines' + "`t" + 'sha256')

foreach ($c in $cases) {
    foreach ($m in $modes) {
        $r = Get-Region $matlab[$m] $c
        if ($null -eq $r) { 'MISSING MATLAB region: ' + $c + '/' + $m; continue }
        $o = Show-Lines ('matlab/' + $m) $r
        $rows.Add('matlab' + "`t" + $c + "`t" + $m + "`t" + $o.Bytes + "`t" + $o.LeadBlank + "`t" + $o.TrailBlank + "`t" + $o.BlankInside + "`t" + $o.NonBlank + "`t" + $o.Sha)
        ('MATLAB ' + $c + ' [' + $m + ']  bytes=' + $o.Bytes + '  lead_blank=' + $o.LeadBlank + '  trail_blank=' + $o.TrailBlank + '  blank_inside=' + $o.BlankInside + '  sha=' + $o.Sha.Substring(0,16))
        ('    lines: ' + $o.Render)
    }
    # pairwise byte comparison of the three MATLAB regions
    $d = Get-Region $matlab['default'] $c
    $cp = Get-Region $matlab['compact'] $c
    $lo = Get-Region $matlab['loose'] $c
    $eqDC = ($d -ceq $cp)
    $eqDL = ($d -ceq $lo)
    $diffDC = ([System.Text.Encoding]::UTF8.GetByteCount($d) - [System.Text.Encoding]::UTF8.GetByteCount($cp))
    ('    MATLAB diff: default==compact ' + $eqDC + '  default==loose ' + $eqDL + '  bytes(default-compact)=' + $diffDC)
}

foreach ($c in $cases) {
    $tlRegions = @{}
    foreach ($m in @('m0','mc','ml')) {
        $p = Join-Path $here ('TL_c6baf980_pre_' + $m + '_' + $c + '.stdout.bin')
        if (-not (Test-Path $p)) { 'MISSING TL bin: ' + $p; continue }
        $t = [System.IO.File]::ReadAllText($p)
        $tlRegions[$m] = $t
        $o = Show-Lines ('tl/' + $m) $t
        $rows.Add('tl_c6baf980' + "`t" + $c + "`t" + $m + "`t" + $o.Bytes + "`t" + $o.LeadBlank + "`t" + $o.TrailBlank + "`t" + $o.BlankInside + "`t" + $o.NonBlank + "`t" + $o.Sha)
        ('TL     ' + $c + ' [' + $m + ']  bytes=' + $o.Bytes + '  lead_blank=' + $o.LeadBlank + '  trail_blank=' + $o.TrailBlank + '  blank_inside=' + $o.BlankInside + '  sha=' + $o.Sha.Substring(0,16))
        ('    lines: ' + $o.Render)
    }
    $eq = ($tlRegions['m0'] -ceq $tlRegions['mc']) -and ($tlRegions['mc'] -ceq $tlRegions['ml'])
    ('    TL diff: default==compact==loose -> ' + $eq)
}

[System.IO.File]::WriteAllLines((Join-Path $here 'fmt_spacing_analysis.tsv'), $rows, $utf8)
('--- wrote fmt_spacing_analysis.tsv rows=' + $rows.Count)

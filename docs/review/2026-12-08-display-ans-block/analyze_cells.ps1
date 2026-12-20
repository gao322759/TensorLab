# Build the per-cell comparison table: TL (4 exes) vs MATLAB, byte level.
# ASCII only. No regex on the MATLAB blob: plain string splitting.
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$utf8 = New-Object System.Text.UTF8Encoding($false)
$out = New-Object System.Collections.Generic.List[string]

function Load-Tsv([string]$path) {
    $map = @{}
    if (-not (Test-Path $path)) { return $map }
    foreach ($line in [System.IO.File]::ReadAllLines($path)) {
        if ($line.StartsWith('#')) { continue }
        $f = $line -split "`t"
        if ($f.Count -lt 5) { continue }
        if ($f[0] -eq 'case') { continue }
        $map[$f[0]] = [pscustomobject]@{ Exit = $f[1]; Bytes = [int]$f[2]; Sha = $f[4] }
    }
    return $map
}

$main = Load-Tsv (Join-Path $here 'tl_display_c6baf980_cells.tsv')
$a61  = Load-Tsv (Join-Path $here 'tl_display_614f2b43_cells.tsv')
$a2a  = Load-Tsv (Join-Path $here 'tl_display_2a1078ce_cells.tsv')
$a0e  = Load-Tsv (Join-Path $here 'tl_display_0e5302f8_cells.tsv')

$mlRaw = [System.IO.File]::ReadAllBytes((Join-Path $here 'MATLAB_ml_driver.stdout.bin'))
$mlText = [System.Text.Encoding]::UTF8.GetString($mlRaw)
$mlCells = @{}
$markerBegin = '===BEGIN '
$parts = $mlText.Split([string[]]@($markerBegin), [System.StringSplitOptions]::None)
foreach ($p in $parts) {
    $i = $p.IndexOf('===')
    if ($i -lt 0) { continue }
    $name = $p.Substring(0, $i)
    if ($name -eq '') { continue }
    $rest = $p.Substring($i + 3).TrimStart([char[]]@([char]13, [char]10))
    $j = $rest.IndexOf('===END ')
    if ($j -ge 0) { $mlCells[$name] = $rest.Substring(0, $j) }
}
$out.Add('#meta analysis_at=' + (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
$out.Add('#meta matlab_cells_parsed=' + $mlCells.Count)
$out.Add('#meta tl_main_cells=' + $main.Count)
$out.Add('')

$out.Add('=== A. cross-exe consistency (cases present in each tsv) ===')
$same = 0
$diff = 0
foreach ($c in ($main.Keys | Sort-Object)) {
    $shas = @()
    foreach ($m in @($main, $a61, $a2a, $a0e)) { if ($m.ContainsKey($c)) { $shas += $m[$c].Sha } }
    $distinct = ($shas | Select-Object -Unique).Count
    $tag = if ($distinct -eq 1) { 'SAME' } else { 'DIFF' }
    if ($distinct -eq 1) { $same++ } else { $diff++ }
    $out.Add($c + "`t" + $tag + "`tinstances=" + $shas.Count + "`t" + ($shas -join ' '))
}
$out.Add('SUBCASE_SAME_cells=' + $same + '  DIFF_cells=' + $diff)
$out.Add('')

$out.Add('=== B. per-cell TL(C6BAF980) vs MATLAB R2026a ===')
foreach ($c in ($main.Keys | Sort-Object)) {
    $binPath = Join-Path $here ('TL_c6baf980_cells_' + $c + '.stdout.bin')
    $tlRaw = @()
    if (Test-Path $binPath) {
        $tlRaw = [System.IO.File]::ReadAllBytes($binPath)
        $tlText = [System.Text.Encoding]::UTF8.GetString($tlRaw)
    } else { $tlText = '<missing bin>' }
    $mlBody = if ($mlCells.ContainsKey($c)) { $mlCells[$c] } else { '<missing matlab block>' }
    $hex = ''
    foreach ($x in $tlRaw) { $hex += ('{0:X2}' -f $x) }
    $out.Add('--- ' + $c + ' ---')
    $out.Add('  TL_bytes=' + $main[$c].Bytes + ' TL_exit=' + $main[$c].Exit + ' TL_sha8=' + $main[$c].Sha.Substring(0,8))
    $out.Add('  TL_hex=' + $hex)
    $out.Add('  TL_txt=' + ($tlText -replace "`r",'<CR>' -replace "`n",'<LF>'))
    $out.Add('  ML_txt=' + ($mlBody -replace "`r",'<CR>' -replace "`n",'<LF>'))
    $out.Add('')
}

$blockCells = @()
$inlineCells = @()
$blankPair = [string][char]10 + [string][char]10
foreach ($c in ($main.Keys | Sort-Object)) {
    $binPath = Join-Path $here ('TL_c6baf980_cells_' + $c + '.stdout.bin')
    if (-not (Test-Path $binPath)) { continue }
    $t = [System.Text.Encoding]::UTF8.GetString([System.IO.File]::ReadAllBytes($binPath))
    $t = $t.Replace([string][char]13 + [string][char]10, [string][char]10)
    if ($t.Contains('ans = ' + $blankPair)) { $blockCells += $c } elseif ($t.Contains('ans = ')) { $inlineCells += $c }
}
$out.Add('=== C. TL form classification ===')
$out.Add('TL_BLOCK: ' + ($blockCells -join ','))
$out.Add('TL_INLINE: ' + ($inlineCells -join ','))
[System.IO.File]::WriteAllLines((Join-Path $here 'analysis_cells.txt'), $out, $utf8)
Write-Output ('written analysis_cells.txt lines=' + $out.Count)
Write-Output ('parsed matlab blocks=' + $mlCells.Count)

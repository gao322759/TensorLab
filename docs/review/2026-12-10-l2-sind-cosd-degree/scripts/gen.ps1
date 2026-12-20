$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$tsv = Join-Path $root 'grid.tsv'
$fx = Join-Path $root 'fx'
if (-not (Test-Path $fx)) { New-Item -ItemType Directory -Path $fx | Out-Null }
$lines = [System.IO.File]::ReadAllLines($tsv)
$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine('% deg_grid.m -- generated from grid.tsv, do not edit by hand')
[void]$sb.AppendLine('% one line per sample point: id  sind  1/sind  cosd  1/cosd')
[void]$sb.AppendLine('% the reciprocal columns make the sign of an exact zero observable (+Inf vs -Inf)')
$n = 0
foreach ($ln in $lines) {
    if ($ln.Trim() -eq '') { continue }
    $p = $ln -split "`t"
    if ($p.Count -ne 2) { throw ('bad grid line: ' + $ln) }
    $id = $p[0].Trim()
    $ex = $p[1].Trim()
    [void]$sb.AppendLine('x = ' + $ex + ';')
    [void]$sb.AppendLine('s = sind(x); c = cosd(x);')
    [void]$sb.AppendLine("fprintf('p$id  %.17g | %.17g | %.17g | %.17g\n', s, 1 ./ s, c, 1 ./ c);")
    $n++
}
$target = Join-Path $fx 'deg_grid.m'
[System.IO.File]::WriteAllText($target, $sb.ToString(), (New-Object System.Text.UTF8Encoding($false)))
"GENERATED=$target"
"POINTS=$n"
"BYTES=$((Get-Item -LiteralPath $target).Length)"
$lf = @(([System.IO.File]::ReadAllBytes($target)) | Where-Object { $_ -eq 10 }).Count
"LF=$lf"

param([Parameter(Mandatory=$true)][string]$RawDir)
# EXPECT table is DERIVED from the MATLAB captures, never hand-written.
# One row per cell: case, ml_exit, EXPECT(LEGAL|PARSE_REJECT), ml_errid_printed
# fail-closed: a missing capture is an ERROR (exit 2), never a silent SKIP.
$enc = New-Object Text.UTF8Encoding($false)
$exitsPath = Join-Path $RawDir 'EXITS-ml.tsv'
if(-not (Test-Path $exitsPath)){ Write-Output "ERROR: missing $exitsPath"; exit 2 }
$exits = @{}
foreach($ln in ([IO.File]::ReadAllLines($exitsPath, $enc))){
    if($ln -match '^(?<c>[^\t]+)\t(?<e>-?[0-9]+)$'){ $exits[$Matches['c']] = [int]$Matches['e'] }
}
$rows = New-Object Collections.ArrayList
[void]$rows.Add("case`tml_exit`texpect`tml_errid_printed")
foreach($c in ($exits.Keys | Sort-Object)){
    $outPath = Join-Path $RawDir "$($c)_ml.out.bin"
    if(-not (Test-Path $outPath)){ Write-Output "ERROR: missing $outPath"; exit 2 }
    $o = [IO.File]::ReadAllText($outPath, $enc)
    $errid = if($o -match 'ERRID='){ 1 } else { 0 }
    $expect = if($exits[$c] -eq 0){ 'LEGAL' } else { 'PARSE_REJECT' }
    [void]$rows.Add(("{0}`t{1}`t{2}`t{3}" -f $c, $exits[$c], $expect, $errid))
}
$out = Join-Path $RawDir 'EXPECT-CSTYLE.tsv'
[IO.File]::WriteAllText($out, (($rows -join "`n") + "`n"), $enc)
$rows -join "`n"
"WROTE $out bytes=$((Get-Item $out).Length) sha=$((Get-FileHash $out -Algorithm SHA256).Hash.ToLower())"
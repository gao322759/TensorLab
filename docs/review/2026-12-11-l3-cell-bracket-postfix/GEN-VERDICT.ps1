param([Parameter(Mandatory=$true)][string]$RawDir,[string]$Tag='r11')
# Verdict table is COMPUTED from the raw captures + the runners' exit tsv. Never hand-written.
# ML_KIND/TL_KIND: OK | SYNTAX | RUNTIME    (exit code decides success; text decides which error class)
# VERDICT: AGREE_OK | SAME_SYNTAX | TL_RUNTIME_VS_ML_SYNTAX | TL_TOO_STRICT | TL_SILENT_ACCEPT
$enc = New-Object Text.UTF8Encoding($false)
function Read-Exits([string]$p){
    $h = @{}
    foreach($ln in ([IO.File]::ReadAllLines($p, $enc))) {
        if($ln -match '^(?<c>[^`t]+)`t(?<e>-?[0-9]+)$') { $h[$Matches['c']] = [int]$Matches['e'] }
    }
    $h
}
$mlExits = Read-Exits (Join-Path $RawDir 'EXITS-ml.tsv')
$tlExits = Read-Exits (Join-Path $RawDir ('EXITS-' + $Tag + '.tsv'))
$cases = $tlExits.Keys | Sort-Object
$rows = @("case`tml_exit`tml_kind`ttl_exit`ttl_kind`tverdict")
function MlKind([int]$code,[string]$err){
    if($code -eq 0){ return 'OK' }
    if($err -match '意外的') { return 'SYNTAX' }
    return 'RUNTIME'
}
function TlKind([int]$code,[string]$err){
    $stripped = ($err -split "`r?`n" | Where-Object { $_ -notmatch '^\[VM [0-9.]+ ms\]\s*$' }) -join "`n"
    if($code -eq 0){ return 'OK' }
    if($stripped -match 'Syntax error|unexpected token') { return 'SYNTAX' }
    return 'RUNTIME'
}
foreach($c in $cases){
    $mle = [IO.File]::ReadAllText((Join-Path $RawDir "$($c)_ml.err.bin"), $enc)
    $tle = [IO.File]::ReadAllText((Join-Path $RawDir "$($c)_$Tag.err.bin"), $enc)
    $mk = MlKind $mlExits[$c] $mle
    $tk = TlKind $tlExits[$c] $tle
    $v = switch ("$mk|$tk") {
        'OK|OK'         { 'AGREE_OK' }
        'SYNTAX|SYNTAX' { 'SAME_SYNTAX' }
        'SYNTAX|RUNTIME'{ 'TL_RUNTIME_VS_ML_SYNTAX' }
        'OK|RUNTIME'    { 'TL_TOO_STRICT' }
        'SYNTAX|OK'     { 'TL_SILENT_ACCEPT' }
        default         { "OTHER_$($mk)_$($tk)" }
    }
    $rows += ("{0}`t{1}`t{2}`t{3}`t{4}`t{5}" -f $c, $mlExits[$c], $mk, $tlExits[$c], $tk, $v)
}
$outFile = Join-Path $RawDir "VERDICT-$Tag.tsv"
[IO.File]::WriteAllText($outFile, (($rows -join "`n") + "`n"), $enc)
$rows -join "`n"
"WROTE $outFile bytes=$((Get-Item $outFile).Length) sha=$((Get-FileHash $outFile -Algorithm SHA256).Hash.ToLower())"
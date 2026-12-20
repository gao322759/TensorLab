param([Parameter(Mandatory=$true)][string]$RawDir,[string]$Tag='r11',[string]$BaseTag='r10')
# ASCII-only by design: CJK literals inside a UTF-8-no-BOM .ps1 are read as ANSI by PS 5.1
# and break the script. All classification is done on ASCII markers.
$enc = New-Object Text.UTF8Encoding($false)
function Read-Exits([string]$p){
    $h = @{}
    foreach($ln in ([IO.File]::ReadAllLines($p, $enc))) {
        if($ln -match '^(?<c>[^\t]+)\t(?<e>-?[0-9]+)$') { $h[$Matches['c']] = [int]$Matches['e'] }
    }
    $h
}
function TlKind([int]$code,[string]$out,[string]$err){
    if($out -match 'ERRID=') { return 'RUNTIME' }
    if($code -ne 0 -and ($err -match 'Syntax error|unexpected token')) { return 'SYNTAX' }
    if($code -ne 0) { return 'ERROR_OTHER' }
    return 'OK'
}
$mlExits = Read-Exits (Join-Path $RawDir 'EXITS-ml.tsv')
$tlExits = Read-Exits (Join-Path $RawDir ('EXITS-' + $Tag + '.tsv'))
$cases = @($tlExits.Keys | Sort-Object)
$rows = New-Object Collections.ArrayList
[void]$rows.Add("case`tml_exit`tml_errB`tml_errid`tml_kind`ttl_exit`ttl_outB`ttl_errid`ttl_kind`tverdict")
$counts = @{}
foreach($c in $cases){
    $mlo = [IO.File]::ReadAllText((Join-Path $RawDir "$($c)_ml.out.bin"), $enc)
    $mlePath = Join-Path $RawDir "$($c)_ml.err.bin"; $mle = [IO.File]::ReadAllText($mlePath, $enc)
    $tloPath = Join-Path $RawDir "$($c)_$Tag.out.bin"; $tlo = [IO.File]::ReadAllText($tloPath, $enc)
    $tle = [IO.File]::ReadAllText((Join-Path $RawDir "$($c)_$Tag.err.bin"), $enc)
    $mlErrId = if($mlo -match 'ERRID=(?<id>\S+)') { $Matches['id'] } else { '-' }
    $tlErrId = if($tlo -match 'ERRID=(?<id>\S+)') { $Matches['id'] } else { '-' }
    # MATLAB: zero stdout + non-zero exit + no ERRID printed => error was raised BEFORE the try block ran
    # (a catchable runtime exception would have printed ERRID). i.e. parse-time rejection.
    $mlKind = if($mlExits[$c] -eq 0) { 'OK' } elseif($mlErrId -eq '-') { 'PARSE' } else { 'RUNTIME' }
    $tlKind = TlKind $tlExits[$c] $tlo $tle
    $v = "$mlKind|$tlKind"
    $verdict = switch ($v) {
        'OK|OK'      { 'AGREE_OK' }
        'PARSE|PARSE' { 'SAME_PARSE_ERROR' }
        'PARSE|RUNTIME' { 'TL_RUNTIME_VS_ML_PARSE' }
        'OK|RUNTIME' { 'TL_TOO_STRICT' }
        'PARSE|OK'   { 'TL_SILENT_ACCEPT' }
        default      { "OTHER_$($v -replace '\|','_')" }
    }
    if(-not $counts.ContainsKey($verdict)) { $counts[$verdict] = 0 }
    $counts[$verdict] = $counts[$verdict] + 1
    [void]$rows.Add(("{0}`t{1}`t{2}`t{3}`t{4}`t{5}`t{6}`t{7}`t{8}`t{9}" -f $c,$mlExits[$c],(Get-Item $mlePath).Length,$mlErrId,$mlKind,$tlExits[$c],(Get-Item $tloPath).Length,$tlErrId,$tlKind,$verdict))
}
$outFile = Join-Path $RawDir "VERDICT-$Tag.tsv"
[IO.File]::WriteAllText($outFile, (($rows -join "`n") + "`n"), $enc)
$rows -join "`n"
"WROTE $outFile bytes=$((Get-Item $outFile).Length) sha=$((Get-FileHash $outFile -Algorithm SHA256).Hash.ToLower())"
($counts.GetEnumerator() | Sort-Object Name | ForEach-Object { "COUNT $($_.Key)=$($_.Value)" }) -join "  "

# ---- cross-check: is this a pre-existing gap or a regression introduced by $Tag? ----
if(Test-Path (Join-Path $RawDir ('EXITS-' + $BaseTag + '.tsv'))){
    $rows2 = New-Object Collections.ArrayList
    [void]$rows2.Add("case`tout_byte_eq`tout_sha_$($BaseTag)`tout_sha_$($Tag)`terr_eq_raw`terr_eq_after_strip_vm")
    foreach($c in $cases){
        $a = Join-Path $RawDir "$($c)_$($BaseTag).out.bin"
        $b = Join-Path $RawDir "$($c)_$($Tag).out.bin"
        $ea = Join-Path $RawDir "$($c)_$($BaseTag).err.bin"
        $eb = Join-Path $RawDir "$($c)_$($Tag).err.bin"
        $sa = (Get-FileHash $a -Algorithm SHA256).Hash.ToLower()
        $sb = (Get-FileHash $b -Algorithm SHA256).Hash.ToLower()
        $ta = ([IO.File]::ReadAllText($ea,$enc)) -replace '\[VM [0-9.]+ ms\]',''
        $tb = ([IO.File]::ReadAllText($eb,$enc)) -replace '\[VM [0-9.]+ ms\]',''
        [void]$rows2.Add(("{0}`t{1}`t{2}`t{3}`t{4}`t{5}" -f $c,($sa -eq $sb),$sa.Substring(0,16),$sb.Substring(0,16),((Get-FileHash $ea -Algorithm SHA256).Hash -eq (Get-FileHash $eb -Algorithm SHA256).Hash),($ta -eq $tb)))
    }
    $out2 = Join-Path $RawDir "CROSS-$BaseTag-$Tag.tsv"
    [IO.File]::WriteAllText($out2, (($rows2 -join "`n") + "`n"), $enc)
    $rows2 -join "`n"
    "WROTE $out2 bytes=$((Get-Item $out2).Length) sha=$((Get-FileHash $out2 -Algorithm SHA256).Hash.ToLower())"
}
param(
    [Parameter(Mandatory=$true)][string]$RawDir,
    [string]$Tag='new',
    [string]$PreTag='r11'
)
# Machine-checkable acceptance for TL-L3-CSTYLE-BRACKET-INDEX.
#
# THREE instruments. One instrument cannot prove three different things:
#   p01 CONTROL    : a RUNTIME error that MUST print ERRID -> proves try/catch is alive.
#                    Fails => PROBE_BROKEN (then absence of ERRID elsewhere proves nothing).
#   p02 TRANSITION : PRE printed ERRID (TL treated it as runtime), POST must NOT
#                    => proves the runtime->parse change happened.
#   p02 POST IS PARSE, NOT CRASH (third condition):
#                    "no ERRID + exit!=0" is ALSO satisfied by a segfault. A crash must
#                    never be booked as success. POST therefore additionally requires:
#                      (a) POST_EXIT == PRE_EXIT (same stable set; PRE is 1)
#                      (b) no known crash code in POST_EXIT
#                      (c) stderr locates the '[' -- either line/column == derived(2,10),
#                          or "position N" with N == derived byte offset (0-based 13 / 1-based 14)
#                      (d) stderr carries a parse/syntax marker
# All derived numbers come from cases\p02.m itself (never hand-written).
#
# Criteria:
#   PARSE_REJECT : ERRID_PRINTED=0 AND EXIT!=0 AND stdout has no 'ERRID='
#   LEGAL        : EXIT==0 AND ERRID_PRINTED=0 AND numeric sequence == MATLAB's
#   CONTROL      : ERRID_PRINTED=1
#   TRANSITION   : everything listed above under (a)-(d) holds
$enc = New-Object Text.UTF8Encoding($false)
$CrashCodes = @(101, 3221225477, 3221226505, 3221225725, 3221221571, -1073741819, -1073741571, -1073740791)
function Read-Exits([string]$p){
    $h = @{}
    if(-not (Test-Path $p)){ return $h }
    foreach($ln in ([IO.File]::ReadAllLines($p, $enc))){
        if($ln -match '^(?<c>[^\t]+)\t(?<e>-?[0-9]+)$'){ $h[$Matches['c']] = [int]$Matches['e'] }
    }
    $h
}
function NumSeq([string]$s){
    $m = [regex]::Matches($s, '[-+]?[0-9]+(?:\.[0-9]+)?(?:[eE][-+]?[0-9]+)?')
    (($m | ForEach-Object { $_.Value }) -join ',')
}
function SetOf([string]$c){
    if($c -eq 'p01'){ return 'control' }
    if($c -eq 'p02'){ return 'transition' }
    if($c -like 'c*'){ return 'extra' }
    return 'main'
}
# ---- derived expectation for p02 (from the case file, not from me) ----
$p02Case = Join-Path (Split-Path -Parent $RawDir) 'cases\p02.m'
if(-not (Test-Path $p02Case)){ $p02Case = Join-Path $PSScriptRoot 'cases\p02.m' }
if(-not (Test-Path $p02Case)){ Write-Output "ERROR: cannot find $p02Case"; exit 2 }
$raw = [IO.File]::ReadAllBytes($p02Case)
$off0 = [Array]::IndexOf($raw, [byte]91)
$cl = [IO.File]::ReadAllLines($p02Case, $enc)
$expLine = 0; $expCol = 0
for($i=0;$i -lt $cl.Count;$i++){ if($cl[$i].Contains('[')){ $expLine = $i + 1; $expCol = $cl[$i].IndexOf('[') + 1; break } }
if($expLine -eq 0 -or $off0 -lt 0){ Write-Output "ERROR: cannot derive '[' position from $p02Case"; exit 2 }
"P02_EXPECT=line $expLine col $expCol offset0 $off0 offset1 $($off0+1)"

$expPath = Join-Path $RawDir 'EXPECT-CSTYLE.tsv'
if(-not (Test-Path $expPath)){ Write-Output "ERROR: missing $expPath (run GEN-EXPECT first)"; exit 2 }
$tlExits  = Read-Exits (Join-Path $RawDir ('EXITS-' + $Tag + '.tsv'))
if($tlExits.Count -eq 0){ Write-Output "ERROR: missing EXITS-$Tag.tsv"; exit 2 }
$preExits = Read-Exits (Join-Path $RawDir ('EXITS-' + $PreTag + '.tsv'))

$rows = New-Object Collections.ArrayList
[void]$rows.Add("case`tset`texpect`texit`terrid_printed`tactual`tverdict")
$n = @{ main_expect=0; main_actual=0; extra_expect=0; extra_actual=0; control_pass=0; control_n=0; transition_pass=0; transition_n=0; crash=0; parsetext=0; fail=0 }
foreach($ln in ([IO.File]::ReadAllLines($expPath, $enc))){
    if($ln -match '^case\t'){ continue }
    $f = $ln -split "`t"
    if($f.Count -lt 4){ continue }
    $c = $f[0]; $mlExit = [int]$f[1]; $expect = $f[2]
    if(-not $tlExits.ContainsKey($c)){ Write-Output "ERROR: no TL exit for $c"; exit 2 }
    $oPath = Join-Path $RawDir "$($c)_$Tag.out.bin"
    if(-not (Test-Path $oPath)){ Write-Output "ERROR: missing $oPath"; exit 2 }
    $out  = [IO.File]::ReadAllText($oPath, $enc)
    $exit = $tlExits[$c]
    $errid = if($out -match 'ERRID='){ 1 } else { 0 }
    $set = SetOf $c
    $verdict = 'FAIL'
    $actual = ''
    if($set -eq 'control'){
        $n.control_n++
        if($errid -eq 1){ $verdict='PASS'; $n.control_pass++; $actual='ERRID_PRINTED' } else { $actual='NO_ERRID'; $n.fail++ }
    }
    elseif($set -eq 'transition'){
        $n.transition_n++
        $prePath = Join-Path $RawDir "$($c)_$PreTag.out.bin"
        if(-not (Test-Path $prePath)){ Write-Output "ERROR: missing $prePath (transition needs a PRE capture)"; exit 2 }
        if(-not $preExits.ContainsKey($c)){ Write-Output "ERROR: no PRE exit for $c"; exit 2 }
        $preOut = [IO.File]::ReadAllText($prePath, $enc)
        $preErrid = if($preOut -match 'ERRID='){ 1 } else { 0 }
        $preExit = $preExits[$c]
        $ePath = Join-Path $RawDir "$($c)_$Tag.err.bin"
        if(-not (Test-Path $ePath)){ Write-Output "ERROR: missing $ePath (cannot tell parse from crash without stderr)"; exit 2 }
        $err = [IO.File]::ReadAllText($ePath, $enc)
        $isCrash = $CrashCodes -contains $exit
        $exitOk = ($exit -ne 0) -and ($exit -eq $preExit)
        $erridOk = ($preErrid -eq 1) -and ($errid -eq 0) -and $exitOk
        $mPos = [regex]::Match($err, '(?i)(?:line|\u884C)\s*[:\uFF1A]?\s*(?<l>\d+)[^\d]{0,12}?(?:column|col|\u5217)\s*[:\uFF1A]?\s*(?<c>\d+)')
        $form = 'none'
        if($mPos.Success){
            $ok = ([int]$mPos.Groups['l'].Value -eq $expLine) -and ([int]$mPos.Groups['c'].Value -eq $expCol)
            $form = if($ok){ 'linecol' } else { 'linecol_mismatch' }
        }
        else {
            $mOff = [regex]::Match($err, '(?i)position\s*(?<p>\d+)')
            if($mOff.Success){
                $pv = [int]$mOff.Groups['p'].Value
                $ok = ($pv -eq $off0) -or ($pv -eq ($off0 + 1))
                $form = if($ok){ 'offset' } else { "offset_mismatch($pv)" }
            }
        }
        $markerOk = $err -match '(?i)parse|syntax|unexpected|\u610F\u5916|\u89E3\u6790|\u8BED\u6CD5'
        $posOk = ($form -eq 'linecol') -or ($form -eq 'offset')
        if($isCrash){
            $verdict='CRASH_NOT_PARSE'; $n.crash++
            $actual = "pre_errid=$preErrid post_errid=$errid exit=$exit crash_code=1"
        }
        elseif(-not $erridOk){
            $n.fail++
            $actual = "pre_errid=$preErrid post_errid=$errid exit=$exit pre_exit=$preExit"
        }
        elseif(-not ($posOk -and $markerOk)){
            $verdict='PARSE_TEXT_UNVERIFIED'; $n.parsetext++
            $actual = "form=$form marker=$markerOk expect=$expLine/$expCol@$off0"
        }
        else {
            $verdict='PASS'; $n.transition_pass++
            $actual = "pre_errid=1 post_errid=0 exit=$exit form=$form"
        }
    }
    elseif($expect -eq 'PARSE_REJECT'){
        if($errid -eq 0 -and $exit -ne 0){ $verdict='PASS' } else { $n.fail++ }
        $actual = "exit=$exit errid=$errid"
    }
    else {
        $mlOut = [IO.File]::ReadAllText((Join-Path $RawDir "$($c)_ml.out.bin"), $enc)
        $same = (NumSeq $out) -eq (NumSeq $mlOut)
        if($exit -eq 0 -and $errid -eq 0 -and $same){ $verdict='PASS' } else { $n.fail++ }
        $actual = "exit=$exit errid=$errid numsEq=$same"
    }
    if($set -eq 'main'){ $n.main_expect++; if($verdict -eq 'PASS'){ $n.main_actual++ } }
    if($set -eq 'extra'){ $n.extra_expect++; if($verdict -eq 'PASS'){ $n.extra_actual++ } }
    [void]$rows.Add(("{0}`t{1}`t{2}`t{3}`t{4}`t{5}`t{6}" -f $c,$set,$expect,$exit,$errid,$actual,$verdict))
}
$outFile = Join-Path $RawDir "CHECK-$Tag.tsv"
[IO.File]::WriteAllText($outFile, (($rows -join "`n") + "`n"), $enc)
$rows -join "`n"
"WROTE $outFile bytes=$((Get-Item $outFile).Length) sha=$((Get-FileHash $outFile -Algorithm SHA256).Hash.ToLower())"
"EXPECT_N(main)=$($n.main_expect)  ACTUAL_N(main)=$($n.main_actual)"
"EXPECT_N(extra)=$($n.extra_expect)  ACTUAL_N(extra)=$($n.extra_actual)"
"CONTROL_PASS=$($n.control_pass)/$($n.control_n)  TRANSITION_PASS=$($n.transition_pass)/$($n.transition_n)  CRASH=$($n.crash)  PARSE_TEXT_UNVERIFIED=$($n.parsetext)"
$broken = ($n.control_n -eq 0) -or ($n.control_pass -ne $n.control_n)
if($broken){
    "PROBE_BROKEN=1  reason=positive control did not print ERRID (catch may be dead; ABSENCE of ERRID proves nothing)"
    exit 1
}
"PROBE_BROKEN=0"
if($n.crash -gt 0){
    "CRASH_NOT_PARSE=1  reason=p02 exited with a crash code: a segfault also has no ERRID and a nonzero exit, so it must never count as a parse-time rejection"
    exit 1
}
"CRASH_NOT_PARSE=0"
if($n.parsetext -gt 0){
    "PARSE_TEXT_UNVERIFIED=1  reason=p02 stderr did not pin the '[' (line $expLine col $expCol, or position $off0/$($off0+1)) with a parse marker; NOT loosened automatically -- report the verbatim stderr, do not widen the criterion"
    exit 1
}
"PARSE_TEXT_UNVERIFIED=0"
$tbroken = ($n.transition_n -eq 0) -or ($n.transition_pass -ne $n.transition_n)
if($tbroken){
    "TRANSITION_FAILED=1  reason=p02 did not move from ERRID_PRINTED=1 (pre) to ERRID_PRINTED=0 (post): the runtime->parse transition did NOT happen"
    exit 1
}
"TRANSITION_FAILED=0"
if($n.fail -eq 0){ "RESULT=PASS  fail=0"; exit 0 } else { "RESULT=FAIL  fail=$($n.fail)"; exit 1 }
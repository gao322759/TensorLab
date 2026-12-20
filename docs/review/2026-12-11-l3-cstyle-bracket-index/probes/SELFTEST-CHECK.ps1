param([string]$Scratch='F:\tl_tmp\cstyle-selftest')
# Self-test for CHECK-CSTYLE.ps1: proves the gate BRANCHES, using synthetic captures.
# No exe, no compiler, no target\ write. Every scenario states what the gate must answer,
# so "the gate passed" can never be an accident of an always-true predicate.
$ErrorActionPreference = 'Stop'
$enc = New-Object Text.UTF8Encoding($false)
$here = $PSScriptRoot
$script:fail = 0
function Setup(){
    if(Test-Path $Scratch){ Remove-Item $Scratch -Recurse -Force }
    New-Item -ItemType Directory -Path (Join-Path $Scratch 'cases') -Force | Out-Null
    New-Item -ItemType Directory -Path (Join-Path $Scratch 'raw') -Force | Out-Null
    Copy-Item (Join-Path $here 'cases\p02.m') (Join-Path $Scratch 'cases\p02.m')
    $raw = Join-Path $Scratch 'raw'
    [IO.File]::WriteAllText((Join-Path $raw 'EXPECT-CSTYLE.tsv'), "case`tml_exit`texpect`tnote`np01`t1`tPARSE_REJECT`tcontrol`np02`t1`tPARSE_REJECT`ttransition`n", $enc)
    [IO.File]::WriteAllText((Join-Path $raw 'p01_r11.out.bin'), "ERRID=RunMat:UnsupportedIndexType`n", $enc)
    [IO.File]::WriteAllText((Join-Path $raw 'p02_r11.out.bin'), "ERRID=RunMat:SliceNonTensor`n", $enc)
    [IO.File]::WriteAllText((Join-Path $raw 'EXITS-r11.tsv'), "p01`t1`np02`t1`n", $enc)
    return $raw
}
function Run($raw, $p01out, $p02out, $p02err, $p01exit, $p02exit){
    [IO.File]::WriteAllText((Join-Path $raw 'p01_new.out.bin'), $p01out, $enc)
    [IO.File]::WriteAllText((Join-Path $raw 'p02_new.out.bin'), $p02out, $enc)
    [IO.File]::WriteAllText((Join-Path $raw 'p02_new.err.bin'), $p02err, $enc)
    [IO.File]::WriteAllText((Join-Path $raw 'EXITS-new.tsv'), "p01`t$p01exit`np02`t$p02exit`n", $enc)
    $txt = (& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $here 'CHECK-CSTYLE.ps1') -RawDir $raw -Tag new -PreTag r11 2>&1 | Out-String)
    return @{ code = $LASTEXITCODE; txt = $txt }
}
function Expect($name, $res, $wantCode, $wantFlags){
    $bad = @()
    if($res.code -ne $wantCode){ $bad += "exit=$($res.code) want=$wantCode" }
    foreach($k in $wantFlags.Keys){
        $hit = $res.txt -match ([regex]::Escape($k))
        if($hit -ne $wantFlags[$k]){ $bad += "$k seen=$hit want=$($wantFlags[$k])" }
    }
    if($bad.Count -eq 0){ "PASS  $name" }
    else { $script:fail++; ("FAIL  " + $name + "  " + ($bad -join '; ')) }
}
$E1 = "ERRID=RunMat:UnsupportedIndexType`n"
$raw = Setup

$r = Run $raw $E1 '' "Error: Syntax error at position 13: unexpected token: LBracket`n" 1 1
Expect 'S1 parse-by-offset => PASS' $r 0 @{ 'RESULT=PASS' = $true; 'CRASH_NOT_PARSE=0' = $true }

$r = Run $raw $E1 '' "Parse error at line 2, column 10: unexpected '['`n" 1 1
Expect 'S2 parse-by-line-col => PASS' $r 0 @{ 'RESULT=PASS' = $true }

$r = Run $raw $E1 '' "Error: Syntax error at position 14: unexpected token`n" 1 1
Expect 'S3 1-based offset accepted' $r 0 @{ 'RESULT=PASS' = $true }

$r = Run $raw $E1 '' '' 1 101
Expect 'S4 crash 101 => CRASH_NOT_PARSE' $r 1 @{ 'CRASH_NOT_PARSE=1' = $true; 'RESULT=PASS' = $false }

$r = Run $raw $E1 '' '' 1 -1073741819
Expect 'S5 access violation => CRASH_NOT_PARSE' $r 1 @{ 'CRASH_NOT_PARSE=1' = $true }

$r = Run $raw $E1 '' "Error: something went wrong`n" 1 1
Expect 'S6 no position => PARSE_TEXT_UNVERIFIED' $r 1 @{ 'PARSE_TEXT_UNVERIFIED=1' = $true }

$r = Run $raw $E1 '' "Error: Syntax error at position 99: unexpected token`n" 1 1
Expect 'S7 wrong offset => PARSE_TEXT_UNVERIFIED' $r 1 @{ 'PARSE_TEXT_UNVERIFIED=1' = $true }

$r = Run $raw $E1 'ERRID=RunMat:SliceNonTensor' "Error: Syntax error at position 13: x`n" 1 1
Expect 'S8 still prints ERRID => TRANSITION_FAILED' $r 1 @{ 'TRANSITION_FAILED=1' = $true }

$r = Run $raw '' '' "Error: Syntax error at position 13: x`n" 1 1
Expect 'S9 dead control => PROBE_BROKEN' $r 1 @{ 'PROBE_BROKEN=1' = $true }

$r = Run $raw $E1 '' "Error: Syntax error at position 13: x`n" 1 2
Expect 'S10 exit mismatch (1 vs 2) => TRANSITION_FAILED' $r 1 @{ 'TRANSITION_FAILED=1' = $true }

"----"
if($script:fail -eq 0){ "SELFTEST=PASS  scenarios=10  failures=0"; exit 0 } else { "SELFTEST=FAIL  scenarios=10  failures=$script:fail"; exit 1 }
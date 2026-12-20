# r13_msgsrc.ps1 -- locate the derivation of the two judge-7 MSGLINE sha values (8e482484.. / 9a2022be..).
# It does NOT assert anything; it prints candidate hashes and greps the r12 baseline table for the
# recorded text, so the expected values can be traced instead of assumed.
# ASCII-only script.
$a1 = 'Error (line 1): lastwarn: too many output arguments'
$a2 = 'Error (line 1): lastwarn: too many input arguments'
$alg = [System.Security.Cryptography.SHA256]::Create()
function HashHex([string]$s, [string]$enc) {
    $b = $null
    if ($enc -eq 'ascii') { $b = [Text.Encoding]::ASCII.GetBytes($s) }
    elseif ($enc -eq 'utf8') { $b = [Text.Encoding]::UTF8.GetBytes($s) }
    elseif ($enc -eq 'uni') { $b = [Text.Encoding]::Unicode.GetBytes($s) }
    $h = $alg.ComputeHash($b)
    return (($h | ForEach-Object { $_.ToString('x2') }) -join '') + '|bytes=' + $b.Length
}
$cands = @(
  @{n='a1_plain'; s=$a1; e='ascii'},
  @{n='a1_lf';    s=($a1 + "`n"); e='ascii'},
  @{n='a1_crlf';  s=($a1 + "`r`n"); e='ascii'},
  @{n='a1_uni';   s=$a1; e='uni'},
  @{n='a1_textonly'; s='lastwarn: too many output arguments'; e='ascii'},
  @{n='a2_plain'; s=$a2; e='ascii'},
  @{n='a2_lf';    s=($a2 + "`n"); e='ascii'},
  @{n='a2_crlf';  s=($a2 + "`r`n"); e='ascii'},
  @{n='a2_uni';   s=$a2; e='uni'},
  @{n='a2_textonly'; s='lastwarn: too many input arguments'; e='ascii'}
)
foreach ($c in $cands) { 'CAND|' + $c.n + '|' + (HashHex $c.s $c.e) }

# where did the expected values come from?
$report = Join-Path (Split-Path $PSScriptRoot -Parent) 'REPORT-LASTWARN-R12.md'
$table  = Join-Path (Split-Path $PSScriptRoot -Parent) 'R12-LASTWARN-BASELINE-TABLE.txt'
foreach ($f in @($report, $table)) {
    if (-not (Test-Path $f)) { 'SRC|ABSENT|' + $f; continue }
    $hit = 0
    foreach ($l in (Get-Content -LiteralPath $f)) {
        if ($l -match '8e482484' -or $l -match '9a2022be') { 'SRC|' + (Split-Path $f -Leaf) + '|' + $l; $hit = $hit + 1 }
    }
    'SRC|' + (Split-Path $f -Leaf) + '|HITS=' + $hit
}
# also look for any recorded too-many-outputs text in the r12 evidence
foreach ($f in @($report, $table)) {
    if (-not (Test-Path $f)) { continue }
    foreach ($l in (Get-Content -LiteralPath $f)) {
        if ($l -match 'too many output arguments' -or $l -match 'too many input arguments') { 'TEXT|' + (Split-Path $f -Leaf) + '|' + $l }
    }
}
'MSGSRC_DONE'

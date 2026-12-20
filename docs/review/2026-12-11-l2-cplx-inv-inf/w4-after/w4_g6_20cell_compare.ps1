# ASCII-only. G6 20-cell (P1..P12 + N1..N8) BEFORE / AFTER / ML machine comparison.
#   BEFORE = 12-11 measured tl_exact0.out.txt   (sha256 pinned to the 12-11 registered value)
#   AFTER  = today's run w4_tl_exact0_after.out.txt (frozen exe tensorlab-52e5a8b0.exe)
#   ML     = R2026a truth ml_exact0.out.txt     (sha256 pinned to the 12-11 registered value)
# Every count is computed at runtime; nothing is hand-written. Exit 1 on any failed check.
$ErrorActionPreference = 'Stop'
$w4 = $PSScriptRoot
$review = Split-Path (Split-Path $w4 -Parent) -Parent
$exact = Join-Path $review '2026-12-11-l2-cplx-exact0-rule'
$probe = Join-Path $exact 'tl_exact0.m'
$beforeF = Join-Path $exact 'tl_exact0.out.txt'
$mlF = Join-Path $exact 'ml_exact0.out.txt'
$afterF = Join-Path $w4 'w4_tl_exact0_after.out.txt'

$SHA_BEFORE_1211 = '405ADBD0B7C244FFE881B5FDFFEF9ACFB83D614A0D27BDB3D691F03CEC3881AB'
$SHA_ML_1211 = '99E0A95B82256E641820D7EE41267679F96AEEDA121E137C9E62E721269443CA'

$fail = New-Object System.Collections.Generic.List[string]

function Sha([string]$p) {
    $b = [System.IO.File]::ReadAllBytes($p)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try { return (($sha.ComputeHash($b) | ForEach-Object { $_.ToString('x2') }) -join '').ToUpper() } finally { $sha.Dispose() }
}
function Check([string]$name, [object]$expect, [object]$actual) {
    $ok = ($expect -eq $actual)
    Write-Output ("{0}|EXPECT={1}|ACTUAL={2}|ASSERT={3}" -f $name, $expect, $actual, $ok)
    if (-not $ok) { $fail.Add($name) }
}
function ParseCell([string]$path) {
    $map = @{}
    $lines = [System.IO.File]::ReadAllLines($path)
    for ($i = 0; $i -lt $lines.Length; $i++) {
        $ln = $lines[$i]
        if ($ln -match '^([PN]\d+) re=(\S+) im=(\S+)$') {
            $map[$Matches[1]] = ('(' + $Matches[2] + ',' + $Matches[3] + ')')
        }
        elseif ($ln -match '^R1 ctrl real Inf\*0 re=(\S+)$') {
            $map['R1'] = $Matches[1]
        }
        elseif ($ln -match '^([PNR]\d+) ERR') {
            $map[$Matches[1]] = 'ERR'
        }
    }
    return $map
}

# ---- 1. derive labels from the probe source (same .m that was run, unchanged) ----
$txt = [System.IO.File]::ReadAllText($probe)
$mm = [regex]::Matches($txt, "fprintf\('([PNR]\d+) ")
$labels = New-Object System.Collections.Generic.List[string]
foreach ($x in $mm) {
    $lab = $x.Groups[1].Value
    if (-not $labels.Contains($lab)) { $labels.Add($lab) }
}
$pLabels = @($labels | Where-Object { $_ -match '^P' })
$nLabels = @($labels | Where-Object { $_ -match '^N' })
$cells = @($labels | Where-Object { $_ -match '^(P|N)' })
Write-Output ("DERIVED_FROM_SOURCE|P_CELLS={0}|N_CELLS={1}|VALUE_CELLS={2}|R1_PRESENT={3}" -f $pLabels.Count, $nLabels.Count, $cells.Count, ($labels -contains 'R1'))
Check 'PROBE_LABELS_NONVACUOUS' $true (($pLabels.Count -gt 0) -and ($nLabels.Count -gt 0))
Check 'PROBE_HAS_R1_CONTROL' $true ($labels -contains 'R1')

# ---- 2. provenance anchors: BEFORE / ML files must be the 12-11 registered artefacts ----
$shaBefore = Sha $beforeF
$shaMl = Sha $mlF
$shaAfter = Sha $afterF
Write-Output ("OUTFILE|BEFORE|BYTES={0}|SHA={1}" -f ([System.IO.FileInfo]::new($beforeF).Length), $shaBefore)
Write-Output ("OUTFILE|ML|BYTES={0}|SHA={1}" -f ([System.IO.FileInfo]::new($mlF).Length), $shaMl)
Write-Output ("OUTFILE|AFTER|BYTES={0}|SHA={1}" -f ([System.IO.FileInfo]::new($afterF).Length), $shaAfter)
Check 'BEFORE_IS_1211_REGISTERED' $SHA_BEFORE_1211 $shaBefore
Check 'ML_IS_1211_REGISTERED' $SHA_ML_1211 $shaMl
Check 'AFTER_IS_DISTINCT_FROM_BEFORE' $false ($shaAfter -eq $shaBefore)
Check 'AFTER_IS_DISTINCT_FROM_ML' $false ($shaAfter -eq $shaMl)
Check 'BEFORE_IS_DISTINCT_FROM_ML' $false ($shaBefore -eq $shaMl)

$bMap = ParseCell $beforeF
$aMap = ParseCell $afterF
$mMap = ParseCell $mlF

# ---- 3. per-cell rows + runtime counts ----
$wentBad = New-Object System.Collections.Generic.List[string]
$wentGood = New-Object System.Collections.Generic.List[string]
$changedStillWrong = New-Object System.Collections.Generic.List[string]
$unchangedEq = 0; $unchangedNe = 0
$beforeEq = 0; $afterEq = 0
foreach ($id in $cells) {
    $b = $bMap[$id]; $a = $aMap[$id]; $m = $mMap[$id]
    if ($null -eq $b) { $fail.Add('MISSING_BEFORE_' + $id) }
    if ($null -eq $a) { $fail.Add('MISSING_AFTER_' + $id) }
    if ($null -eq $m) { $fail.Add('MISSING_ML_' + $id) }
    $bEq = ($b -eq $m)
    $aEq = ($a -eq $m)
    $chg = ($b -ne $a)
    if ($bEq) { $beforeEq++ }
    if ($aEq) { $afterEq++ }
    if ($bEq -and (-not $aEq)) { $wentBad.Add($id) }
    if ((-not $bEq) -and $aEq) { $wentGood.Add($id) }
    if ($chg -and (-not $bEq) -and (-not $aEq)) { $changedStillWrong.Add($id) }
    if ((-not $chg) -and $aEq) { $unchangedEq++ }
    if ((-not $chg) -and (-not $aEq)) { $unchangedNe++ }
    Write-Output ("ROW|{0}|BEFORE={1}|AFTER={2}|ML={3}|BEFORE_EQ_ML={4}|AFTER_EQ_ML={5}|CHANGED={6}" -f $id, $b, $a, $m, $bEq, $aEq, $chg)
}
Write-Output ("ROWS|EXPECT_N=20|ACTUAL_N={0}" -f $cells.Count)
Check 'ROWS_IS_20' 20 $cells.Count
Write-Output ("COUNT|BEFORE_EQ_ML={0}|AFTER_EQ_ML={1}|WENT_BAD={2}|WENT_GOOD={3}|CHANGED_STILL_WRONG={4}|UNCHANGED_EQ={5}|UNCHANGED_NOT_EQ={6}" -f $beforeEq, $afterEq, $wentBad.Count, $wentGood.Count, $changedStillWrong.Count, $unchangedEq, $unchangedNe)
Write-Output ("WENT_BAD_IDS={0}" -f ($wentBad -join ','))
Write-Output ("WENT_GOOD_IDS={0}" -f ($wentGood -join ','))
Write-Output ("CHANGED_STILL_WRONG_IDS={0}" -f ($changedStillWrong -join ','))
Check 'COUNT_DECOMP_BEFORE' $cells.Count ($beforeEq + ($cells.Count - $beforeEq))
Check 'COUNT_DECOMP_AFTER' $cells.Count ($afterEq + ($cells.Count - $afterEq))
$partitionTotal = $wentGood.Count + $wentBad.Count + $changedStillWrong.Count + $unchangedEq + $unchangedNe
Check 'COUNT_FIVE_WAY_PARTITION' $cells.Count $partitionTotal
$regVerdict = 'ZERO_REGRESSION'
if ($wentBad.Count -ne 0) { $regVerdict = 'REGRESSION_PRESENT' }
Write-Output ("REGRESSION|EXPECT_N=0|ACTUAL_N={0}|VERDICT={1}" -f $wentBad.Count, $regVerdict)
Check 'REGRESSION_ZERO' 0 $wentBad.Count

# ---- 4. card-face three cells (must all hold; any miss is a conflict report, not a softened conclusion) ----
$p7 = $aMap['P7']; $n5 = $aMap['N5']; $n7 = $aMap['N7']
Write-Output ("CARD_FACE|P7|EXPECT=(0,Inf)|ACTUAL={0}|OK={1}" -f $p7, ($p7 -eq '(0,Inf)'))
Write-Output ("CARD_FACE|N5|EXPECT=(NaN,0)|ACTUAL={0}|OK={1}" -f $n5, ($n5 -eq '(NaN,0)'))
Write-Output ("CARD_FACE|N7|EXPECT=(NaN,NaN)|ACTUAL={0}|OK={1}" -f $n7, ($n7 -eq '(NaN,NaN)'))
Check 'CARD_FACE_P7_IS_0_INF' '(0,Inf)' $p7
Check 'CARD_FACE_N5_IS_NAN_0' '(NaN,0)' $n5
Check 'CARD_FACE_N7_IS_NAN_NAN' '(NaN,NaN)' $n7

# ---- 5. control row R1 (real scalar Inf*0) must be untouched ----
if ($labels -contains 'R1') {
    Write-Output ("CONTROL|R1|BEFORE={0}|AFTER={1}|ML={2}" -f $bMap['R1'], $aMap['R1'], $mMap['R1'])
    Check 'R1_AFTER_UNCHANGED' $bMap['R1'] $aMap['R1']
}

if ($fail.Count -gt 0) {
    Write-Output ("VERDICT=FAIL|FAILED={0}" -f ($fail -join ','))
    exit 1
}
Write-Output 'VERDICT=PASS'
exit 0

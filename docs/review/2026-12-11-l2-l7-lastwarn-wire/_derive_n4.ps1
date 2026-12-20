# _derive_n4.ps1 -- R17-compliant derivation for gate cell N4.
# EXPECT_N is DERIVED from the R2026a evidence file (never typed as a constant here):
#   ml_empty_char.out.txt  line S1  ->  class / size / numel / ischar of the EMPTY record
# ACTUAL_N is parsed from the probe's own output line:
#   CELL|N4|nclass=..|n1=..|n2=..|nnumel=..|nischar=..
# Both are printed in the same run with MATCH=..., so neither side is a hand-written truth.
param(
    [string]$MlTruth  = 'F:\tl_tmp\r13\ml_empty_char.out.txt',
    [string]$ProbeOut = 'F:\tl_tmp\r13\gate_lastwarn_cells.out.txt'
)
$ErrorActionPreference = 'Stop'

if (-not (Test-Path $MlTruth))  { "ABORT|ml_truth_missing|$MlTruth"; exit 2 }
if (-not (Test-Path $ProbeOut)) { "ABORT|probe_out_missing|$ProbeOut"; exit 2 }

# ---- EXPECT_N: derived from the R2026a evidence file ----
$mlLine = (Get-Content -LiteralPath $MlTruth -Encoding UTF8) | Where-Object { $_ -match '^S1\|' } | Select-Object -First 1
if (-not $mlLine) { "ABORT|ml_s1_line_missing"; exit 2 }
"ML_S1_RAW|$mlLine"
$mlClass  = if ($mlLine -match 'class=([A-Za-z]+)')      { $matches[1] } else { 'NA' }
$mlSize   = if ($mlLine -match 'size=\[(\d+) (\d+)\]')   { @([int]$matches[1], [int]$matches[2]) } else { @(-1,-1) }
$mlNumel  = if ($mlLine -match 'numel=(\d+)')            { [int]$matches[1] } else { -1 }
$mlIschar = if ($mlLine -match 'ischar=(\d+)')           { [int]$matches[1] } else { -1 }
# EXPECT_N := 1 iff the measured truth says "0x0 char with numel 0"
$expectN = if (($mlSize[0] -eq 0) -and ($mlSize[1] -eq 0) -and ($mlNumel -eq 0) -and ($mlIschar -eq 1) -and ($mlClass -eq 'char')) { 1 } else { 0 }
"EXPECT_SOURCE|$MlTruth|line=S1|class=$mlClass|size=[$($mlSize[0]) $($mlSize[1])]|numel=$mlNumel|ischar=$mlIschar"

# ---- ACTUAL_N: parsed from the probe output ----
$cell = (Get-Content -LiteralPath $ProbeOut -Encoding UTF8) | Where-Object { $_ -match '^CELL\|N4\|' } | Select-Object -First 1
if (-not $cell) { "ABORT|cell_n4_missing"; exit 2 }
"CELL_N4_RAW|$cell"
if ($cell -match '\|ERR\|') {
    "EXPECT_N=$expectN|ACTUAL_N=ERR|MATCH=0"
    "VERDICT|FAIL|n4_raised"
    exit 1
}
$pClass  = if ($cell -match 'nclass=([A-Za-z]+)')   { $matches[1] } else { 'NA' }
$pN1     = if ($cell -match 'n1=(-?\d+)')           { [int]$matches[1] } else { -1 }
$pN2     = if ($cell -match 'n2=(-?\d+)')           { [int]$matches[1] } else { -1 }
$pNumel  = if ($cell -match 'nnumel=(-?\d+)')       { [int]$matches[1] } else { -1 }
$pIschar = if ($cell -match 'nischar=(-?\d+)')      { [int]$matches[1] } else { -1 }
$actualN = if (($pN1 -eq 0) -and ($pN2 -eq 0) -and ($pNumel -eq 0) -and ($pIschar -eq 1) -and ($pClass -eq 'char')) { 1 } else { 0 }

"EXPECT_N=$expectN|ACTUAL_N=$actualN|MATCH=$(if ($expectN -eq $actualN) { 1 } else { 0 })"
"ACTUAL_DETAIL|class=$pClass|size=[$pN1 $pN2]|numel=$pNumel|ischar=$pIschar"
if ($expectN -ne $actualN) { "VERDICT|FAIL|empty_form_differs_from_R2026a"; exit 1 }
"VERDICT|PASS|empty_form_matches_R2026a_0x0_char"

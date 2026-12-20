# insert_region.ps1  (ASCII only; R23 compliant -- anchors are pure ASCII)
# -Target <abs file> -Frag <abs file> -Heading <ASCII regex> [-BeforeBlank]
# Inserts the fragment immediately before the line matched by Heading (or before the blank line
# that precedes it when -BeforeBlank is given). Fail-closed on anchor count and reverse proof.
# Region checks use bytes held in memory from THIS run (prefix / suffix / fragment), so nothing is
# inferred from length arithmetic (R22) and no two names are compared to themselves (R24).
param(
  [Parameter(Mandatory = $true)][string]$Target,
  [Parameter(Mandatory = $true)][string]$Frag,
  [Parameter(Mandatory = $true)][string]$Heading,
  [switch]$BeforeBlank
)
$ErrorActionPreference = 'Stop'

function Sha([byte[]]$b) {
  return ((([Security.Cryptography.SHA256]::Create().ComputeHash($b)) | ForEach-Object { $_.ToString('X2') }) -join '')
}
function Same([byte[]]$a, [byte[]]$b) {
  if ($a.Length -ne $b.Length) { return $false }
  for ($i = 0; $i -lt $a.Length; $i++) { if ($a[$i] -ne $b[$i]) { return $false } }
  return $true
}
function FirstDiff([byte[]]$a, [byte[]]$b) {
  $n = [Math]::Min($a.Length, $b.Length)
  for ($i = 0; $i -lt $n; $i++) { if ($a[$i] -ne $b[$i]) { return $i } }
  if ($a.Length -ne $b.Length) { return $n }
  return -1
}
function Slice([byte[]]$src, [int]$start, [int]$len) {
  $out = New-Object byte[] $len
  [Array]::Copy($src, $start, $out, 0, $len)
  return , $out
}

$PreBytes = [IO.File]::ReadAllBytes($Target)
$PreText = [IO.File]::ReadAllText($Target, [Text.Encoding]::UTF8)
$Sep = "`n"; if ($PreText -match "`r`n") { $Sep = "`r`n" }
$Lines = $PreText -split [regex]::Escape($Sep)

$Hits = @()
for ($i = 0; $i -lt $Lines.Length; $i++) { if ($Lines[$i] -match $Heading) { $Hits += $i } }
'EXPECT_MATCHES=1 ACTUAL_MATCHES={0}' -f $Hits.Count
if ($Hits.Count -ne 1) { throw 'ANCHOR_MISMATCH: heading regex must match exactly one line' }
$At = $Hits[0]
if ($BeforeBlank -and $At -gt 0 -and $Lines[$At - 1] -eq '') { $At = $At - 1 }
'INSERT_AT_LINE={0} (1-based {1})' -f $At, ($At + 1)

if ($At -gt 0 -and -not $Lines[$At - 1].StartsWith('- ') -and -not $Lines[$At - 1].StartsWith('  - ') -and $Lines[$At] -ne '') {
  'WARN: previous non-blank line does not look like a bullet (informational)'
}

$Prefix = @(); if ($At -gt 0) { $Prefix = $Lines[0..($At - 1)] }
$Suffix = @($Lines[$At..($Lines.Length - 1)])
$PrefixText = (($Prefix -join $Sep) + $Sep)
$SuffixText = ($Suffix -join $Sep)
$PrefixLen = [Text.Encoding]::UTF8.GetByteCount($PrefixText)
$SuffixLen = [Text.Encoding]::UTF8.GetByteCount($SuffixText)

# reverse proof: prefix + suffix must reproduce PRE bytes exactly
$BackBytes = [Text.Encoding]::UTF8.GetBytes($PrefixText + $SuffixText)
'REVERSE_EXACT={0} REVERSE_FIRST_DIFF={1} BACK_LEN={2} PRE_LEN={3}' -f (Same $BackBytes $PreBytes), (FirstDiff $BackBytes $PreBytes), $BackBytes.Length, $PreBytes.Length
if (-not (Same $BackBytes $PreBytes)) { throw 'REVERSE_PROOF_FAILED, not writing' }

$FragText = [IO.File]::ReadAllText($Frag, [Text.Encoding]::UTF8)
$FragNorm = ($FragText -replace "`r`n", "`n") -replace "`r", "`n"
if ($Sep -eq "`r`n") { $FragNorm = $FragNorm -replace "`n", "`r`n" }
$NewLines = $FragNorm -split [regex]::Escape($Sep)
while ($NewLines.Length -gt 0 -and $NewLines[$NewLines.Length - 1] -eq '') { $NewLines = $NewLines[0..($NewLines.Length - 2)] }
$InsertText = (($NewLines -join $Sep) + $Sep)
$InsertBytes = [Text.Encoding]::UTF8.GetBytes($InsertText)
'INSERT_LINES={0} INSERT_BYTES={1}' -f $NewLines.Length, $InsertBytes.Length

[IO.File]::WriteAllBytes($Target, [Text.Encoding]::UTF8.GetBytes($PrefixText + $InsertText + $SuffixText))
$PostBytes = [IO.File]::ReadAllBytes($Target)
'POST_BYTES={0}' -f $PostBytes.Length
'POST_SHA={0}' -f (Sha $PostBytes)
'DELTA_BYTES={0}' -f ($PostBytes.Length - $PreBytes.Length)

# region 1: prefix unchanged  (A = post head, B = pre head, distinct sources)
$A_Prefix = Slice $PostBytes 0 $PrefixLen
$B_Prefix = Slice $PreBytes 0 $PrefixLen
'A_LEN={0}' -f $A_Prefix.Length
'B_LEN={0}' -f $B_Prefix.Length
'A_SHA={0}' -f (Sha $A_Prefix)
'B_SHA={0}' -f (Sha $B_Prefix)
'PREFIX_Same()={0}' -f (Same $A_Prefix $B_Prefix)
'PREFIX_FIRST_DIFF={0}' -f (FirstDiff $A_Prefix $B_Prefix)

# region 2: inserted block == fragment bytes
$A_Ins = Slice $PostBytes $PrefixLen $InsertBytes.Length
'(INSERT_Same()={0}) (INSERT_FIRST_DIFF={1})' -f (Same $A_Ins $InsertBytes), (FirstDiff $A_Ins $InsertBytes)

# region 3: suffix unchanged
$A_Suf = Slice $PostBytes ($PostBytes.Length - $SuffixLen) $SuffixLen
$B_Suf = Slice $PreBytes ($PreBytes.Length - $SuffixLen) $SuffixLen
'SUFFIX_T_LEN={0}' -f $SuffixLen
'SUFFIX_Same()={0}' -f (Same $A_Suf $B_Suf)
'SUFFIX_FIRST_DIFF={0}' -f (FirstDiff $A_Suf $B_Suf)

# verify_meta_r23note.ps1  (ASCII only; R23 compliant)
# Re-checks the R23-note insertion into META-RULES.md using DISTINCT names and real byte comparison.
# PRE bytes are not on disk anymore, so PRE is reconstructed by removing the inserted block
# (8 lines immediately before the "### R24" heading) and then checked against the PRE sha recorded
# at write time (5C4C7C6E...). Equality with a recorded constant is an independent check.
$ErrorActionPreference = 'Stop'
$root = Split-Path (Split-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) -Parent) -Parent
$MetaPath = Join-Path $root 'docs\review\2026-12-09-final-regate\META-RULES.md'
$FragPath = Join-Path $PSScriptRoot '_meta-r23-note.md'

$PRE_LEN_RECORDED = 78756
$PRE_SHA_RECORDED = '5C4C7C6EC55701E629F7670CE5084DFC7CF84DE60E3D65C5538BEA6838233158'
$INSERT_LINES_RECORDED = 8
$INSERT_BYTES_RECORDED = 1936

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

$PostBytes = [IO.File]::ReadAllBytes($MetaPath)
$PostText = [IO.File]::ReadAllText($MetaPath, [Text.Encoding]::UTF8)
$Sep = "`n"; if ($PostText -match "`r`n") { $Sep = "`r`n" }
$Lines = $PostText -split [regex]::Escape($Sep)

$Hits = @()
for ($i = 0; $i -lt $Lines.Length; $i++) { if ($Lines[$i] -match '^### R24') { $Hits += $i } }
'EXPECT_MATCHES=1 ACTUAL_MATCHES={0}' -f $Hits.Count
if ($Hits.Count -ne 1) { throw 'ANCHOR_MISMATCH' }
$iR24 = $Hits[0]
'R24_HEADING_LINE={0} (1-based {1})' -f $iR24, ($iR24 + 1)

$iIns = $iR24 - $INSERT_LINES_RECORDED
$PrefixLines = @(); if ($iIns -gt 0) { $PrefixLines = $Lines[0..($iIns - 1)] }
$InsertLines = @($Lines[$iIns..($iR24 - 1)])
$SuffixLines = @($Lines[$iR24..($Lines.Length - 1)])
'SPLIT prefix={0} inserted={1} suffix={2}' -f $PrefixLines.Length, $InsertLines.Length, $SuffixLines.Length

$PrefixBytes = [Text.Encoding]::UTF8.GetBytes((($PrefixLines -join $Sep) + $Sep))
$InsertBytesPost = [Text.Encoding]::UTF8.GetBytes((($InsertLines -join $Sep) + $Sep))
$SuffixBytes = [Text.Encoding]::UTF8.GetBytes(($SuffixLines -join $Sep))

# 1) inserted region on disk vs fragment re-normalized (real byte comparison, distinct sources)
$FragText = [IO.File]::ReadAllText($FragPath, [Text.Encoding]::UTF8)
$FragNorm = ($FragText -replace "`r`n", "`n") -replace "`r", "`n"
if ($Sep -eq "`r`n") { $FragNorm = $FragNorm -replace "`n", "`r`n" }
$FragSplit = $FragNorm -split [regex]::Escape($Sep)
while ($FragSplit.Length -gt 0 -and $FragSplit[$FragSplit.Length - 1] -eq '') { $FragSplit = $FragSplit[0..($FragSplit.Length - 2)] }
$FragBytes = [Text.Encoding]::UTF8.GetBytes((($FragSplit -join $Sep) + $Sep))
'A_LEN={0}' -f $InsertBytesPost.Length
'B_LEN={0}' -f $FragBytes.Length
'A_SHA={0}' -f (Sha $InsertBytesPost)
'B_SHA={0}' -f (Sha $FragBytes)
'INSERT_Same()={0}' -f (Same $InsertBytesPost $FragBytes)
'INSERT_FIRST_DIFF={0}' -f (FirstDiff $InsertBytesPost $FragBytes)

# 2) reconstructed PRE (prefix + suffix) vs PRE recorded at write time
$ReconBytes = [Text.Encoding]::UTF8.GetBytes((($PrefixLines + $SuffixLines) -join $Sep))
'RECON_LEN={0}' -f $ReconBytes.Length
'PRE_LEN_RECORDED={0}' -f $PRE_LEN_RECORDED
'RECON_SHA={0}' -f (Sha $ReconBytes)
'PRE_SHA_RECORDED={0}' -f $PRE_SHA_RECORDED
'RECON_EQ_RECORDED_SHA={0}' -f ((Sha $ReconBytes) -eq $PRE_SHA_RECORDED)
'RECON_EQ_RECORDED_LEN={0}' -f ($ReconBytes.Length -eq $PRE_LEN_RECORDED)

# 3) whole-file recomposition: prefix + insert + suffix == post (byte level)
$WholeBytes = [Text.Encoding]::UTF8.GetBytes((($PrefixLines + $InsertLines + $SuffixLines) -join $Sep))
'WHOLE_Same()={0}' -f (Same $WholeBytes $PostBytes)
'WHOLE_FIRST_DIFF={0}' -f (FirstDiff $WholeBytes $PostBytes)
'POST_BYTES={0} POST_SHA={1}' -f $PostBytes.Length, (Sha $PostBytes)
'INSERT_BYTES_RECORDED={0} ACTUAL_INSERT_BYTES={1}' -f $INSERT_BYTES_RECORDED, $InsertBytesPost.Length

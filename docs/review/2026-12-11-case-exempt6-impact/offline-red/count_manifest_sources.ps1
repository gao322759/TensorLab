# count_manifest_sources.ps1  (ASCII only; R23 compliant -- search markers are read from data files)
# Counts, among MANIFEST table data rows (lines starting with '| `'), how many are marked
# "reconstructed" vs "original snapshot". Both sides of every assertion are derived by the script
# using two independent methods (row scan vs regex match count), per R17 addendum 2.
$ErrorActionPreference = 'Stop'
$root = Split-Path (Split-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) -Parent) -Parent
$ManifestPath = Join-Path $root 'docs\review\2026-12-11-ruler-tracking-audit\ruler-backup\provenance\MANIFEST.txt'
$MarkerRecon = ([IO.File]::ReadAllText((Join-Path $PSScriptRoot '_src-recon.txt'), [Text.Encoding]::UTF8)).Trim()
$MarkerOrig = ([IO.File]::ReadAllText((Join-Path $PSScriptRoot '_src-orig.txt'), [Text.Encoding]::UTF8)).Trim()

$Lines = [IO.File]::ReadAllLines($ManifestPath, [Text.Encoding]::UTF8)
$Rows = @()
foreach ($ln in $Lines) { if ($ln.StartsWith('| `')) { $Rows += $ln } }
'DATA_ROWS={0}' -f $Rows.Length

# method A: per-row scan
$RowRecon = 0; $RowOrig = 0; $RowBoth = 0; $RowNeither = 0
foreach ($r in $Rows) {
  $isR = $r.Contains($MarkerRecon)
  $isO = $r.Contains($MarkerOrig)
  if ($isR -and $isO) { $RowBoth++ }
  elseif ($isR) { $RowRecon++ }
  elseif ($isO) { $RowOrig++ }
  else { $RowNeither++ }
}
# method B: independent regex count over the joined row text
$Joined = ($Rows -join "`n")
$ReconMatches = ([regex]::Matches($Joined, [regex]::Escape($MarkerRecon))).Count
$OrigMatches = ([regex]::Matches($Joined, [regex]::Escape($MarkerOrig))).Count

'EXPECT_N(recon)= methodA {0}' -f $RowRecon
'ACTUAL_N(recon)= methodB {0}' -f $ReconMatches
'ASSERT_RECON_EQ={0}' -f ($RowRecon -eq $ReconMatches)
'EXPECT_N(orig)=  methodA {0}' -f $RowOrig
'ACTUAL_N(orig)=  methodB {0}' -f $OrigMatches
'ASSERT_ORIG_EQ={0}' -f ($RowOrig -eq $OrigMatches)
'ROWS_BOTH={0} ROWS_NEITHER={1}' -f $RowBoth, $RowNeither
'ASSERT_PARTITION={0}' -f (($RowRecon + $RowOrig + $RowBoth + $RowNeither) -eq $Rows.Length)
if (-not ($RowRecon -eq $ReconMatches -and $RowOrig -eq $OrigMatches -and $RowBoth -eq 0 -and $RowNeither -eq 0)) {
  'ASSERT_ALL_OK=False'
} else {
  'ASSERT_ALL_OK=True'
}

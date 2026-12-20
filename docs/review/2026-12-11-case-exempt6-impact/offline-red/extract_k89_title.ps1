# extract_k89_title.ps1  (ASCII only; R23 compliant -- the anchor is the pure-ASCII prefix '### K89')
# Extracts the K89 heading line verbatim to a fragment file so replace_one.ps1 never needs a
# hand-retyped copy of it (no transcription risk). Asserts exactly one match.
$ErrorActionPreference = 'Stop'
$RootDir = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)))
$GapsPath = Join-Path $RootDir 'docs\gaps.md'
$OutPath = Join-Path $PSScriptRoot '_gaps-k89-title-old.txt'

function Sha([byte[]]$Bytes) { return ([Security.Cryptography.SHA256]::Create().ComputeHash($Bytes) | ForEach-Object { $_.ToString('X2') }) -join '' }

$AllLines = [IO.File]::ReadAllLines($GapsPath, [Text.Encoding]::UTF8)
$HitIdx = @()
for ($LineIdx = 0; $LineIdx -lt $AllLines.Length; $LineIdx++) {
  if ($AllLines[$LineIdx] -match '^### K89') { $HitIdx += $LineIdx }
}
'TOTAL_LINES={0}' -f $AllLines.Length
'EXPECT_MATCHES=1 ACTUAL_MATCHES={0}' -f $HitIdx.Count
if ($HitIdx.Count -ne 1) { throw 'ANCHOR_MISMATCH: heading prefix ### K89 must match exactly one line' }
$HeadingLine = $AllLines[$HitIdx[0]]
'HEADING_1BASED_LINE={0}' -f ($HitIdx[0] + 1)
$OutBytes = (New-Object Text.UTF8Encoding($false)).GetBytes($HeadingLine)
[IO.File]::WriteAllBytes($OutPath, $OutBytes)
'OUT_FILE=' + (Split-Path -Leaf $OutPath)
'OUT_BYTES={0}' -f $OutBytes.Length
'OUT_SHA=' + (Sha $OutBytes)
'OUT_LAST_TWO={0:X2}{1:X2}' -f $OutBytes[$OutBytes.Length - 2], $OutBytes[$OutBytes.Length - 1]

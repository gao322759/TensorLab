# extract_line_ascii.ps1  (ASCII only; R23 compliant -- caller supplies an ASCII regex)
# -Target <path> -Match <ASCII regex> -Out <path>
# Writes the single matching line (no trailing newline) to -Out, asserting exactly one match.
param(
  [Parameter(Mandatory = $true)][string]$Target,
  [Parameter(Mandatory = $true)][string]$Match,
  [Parameter(Mandatory = $true)][string]$Out
)
$ErrorActionPreference = 'Stop'
function Sha([byte[]]$Bytes) { return ([Security.Cryptography.SHA256]::Create().ComputeHash($Bytes) | ForEach-Object { $_.ToString('X2') }) -join '' }
$AllLines = [IO.File]::ReadAllLines($Target, [Text.Encoding]::UTF8)
$HitIdx = @()
for ($LineIdx = 0; $LineIdx -lt $AllLines.Length; $LineIdx++) {
  if ($AllLines[$LineIdx] -match $Match) { $HitIdx += $LineIdx }
}
'TOTAL_LINES={0}' -f $AllLines.Length
'MATCH_REGEX={0}' -f $Match
'EXPECT_MATCHES=1 ACTUAL_MATCHES={0}' -f $HitIdx.Count
if ($HitIdx.Count -ne 1) { throw 'ANCHOR_MISMATCH: regex must match exactly one line' }
'MATCH_1BASED_LINE={0}' -f ($HitIdx[0] + 1)
$LineBytes = (New-Object Text.UTF8Encoding($false)).GetBytes($AllLines[$HitIdx[0]])
[IO.File]::WriteAllBytes($Out, $LineBytes)
'OUT_BYTES={0}' -f $LineBytes.Length
'OUT_SHA=' + (Sha $LineBytes)

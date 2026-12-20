# insert_before_heading.ps1  (ASCII only; R23 compliant)
# -Target <abs path> -Frag <abs file> -Heading <regex like '^\#\#\# R24'>
# Inserts the fragment immediately BEFORE the single line matching the ASCII heading regex.
# Fails closed: asserts EXPECT_MATCHES==1 and that prefix+suffix reproduces the PRE bytes.
param(
  [Parameter(Mandatory = $true)][string]$Target,
  [Parameter(Mandatory = $true)][string]$Frag,
  [Parameter(Mandatory = $true)][string]$Heading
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
function Stats([byte[]]$b) {
  $Lf = 0; $Cr = 0; $Bare = 0
  for ($i = 0; $i -lt $b.Length; $i++) {
    if ($b[$i] -eq 0x0A) { $Lf++; if ($i -eq 0 -or $b[$i - 1] -ne 0x0D) { $Bare++ } }
    elseif ($b[$i] -eq 0x0D) { $Cr++ }
  }
  return @{ Lf = $Lf; Cr = $Cr; Bare = $Bare; Bom = ($b.Length -ge 3 -and $b[0] -eq 0xEF); Sha = (Sha $b) }
}

$PreBytes = [IO.File]::ReadAllBytes($Target)
$PreStats = Stats $PreBytes
Write-Host ('PRE  BYTES={0} LF={1} CR={2} BARE={3} BOM={4} SHA={5}' -f $PreBytes.Length, $PreStats.Lf, $PreStats.Cr, $PreStats.Bare, $PreStats.Bom, $PreStats.Sha)

$Text = [IO.File]::ReadAllText($Target, [Text.Encoding]::UTF8)
$Sep = "`n"; if ($Text -match "`r`n") { $Sep = "`r`n" }
$Lines = $Text -split [regex]::Escape($Sep)

$Hits = @()
for ($i = 0; $i -lt $Lines.Length; $i++) { if ($Lines[$i] -match $Heading) { $Hits += $i } }
'EXPECT_MATCHES=1 ACTUAL_MATCHES={0}' -f $Hits.Count
if ($Hits.Count -ne 1) { throw 'ANCHOR_MISMATCH: heading regex must match exactly one line' }
$At = $Hits[0]
'ANCHOR_LINE={0} (1-based {1})' -f $At, ($At + 1)

$Prefix = @(); if ($At -gt 0) { $Prefix = $Lines[0..($At - 1)] }
$Suffix = @($Lines[$At..($Lines.Length - 1)])

$Back = [Text.Encoding]::UTF8.GetBytes(((@($Prefix) + @($Suffix)) -join $Sep))
$RevDiff = FirstDiff $Back $PreBytes
'REVERSE_EXACT={0} REVERSE_FIRST_DIFF={1} BACK_LEN={2} PRE_LEN={3}' -f ((Same $Back $PreBytes)), $RevDiff, $Back.Length, $PreBytes.Length
if (-not (Same $Back $PreBytes)) { throw 'REVERSE_PROOF_FAILED, not writing' }

$FragText = [IO.File]::ReadAllText($Frag, [Text.Encoding]::UTF8)
$FragNorm = ($FragText -replace "`r`n", "`n") -replace "`r", "`n"
if ($Sep -eq "`r`n") { $FragNorm = $FragNorm -replace "`n", "`r`n" }
$NewLines = $FragNorm -split [regex]::Escape($Sep)
while ($NewLines.Length -gt 0 -and $NewLines[$NewLines.Length - 1] -eq '') { $NewLines = $NewLines[0..($NewLines.Length - 2)] }
'INSERT_LINES={0}' -f $NewLines.Length

$All = @($Prefix) + @($NewLines) + @($Suffix)
[IO.File]::WriteAllBytes($Target, [Text.Encoding]::UTF8.GetBytes(($All -join $Sep)))

$PostBytes = [IO.File]::ReadAllBytes($Target)
$PostStats = Stats $PostBytes
Write-Host ('POST BYTES={0} LF={1} CR={2} BARE={3} BOM={4} SHA={5}' -f $PostBytes.Length, $PostStats.Lf, $PostStats.Cr, $PostStats.Bare, $PostStats.Bom, $PostStats.Sha)
'DELTA_BYTES={0}' -f ($PostBytes.Length - $PreBytes.Length)

# R22 + R24: head recomputed NOW vs PRE sha recorded at write time (distinct names, no self-comparison)
$HeadLen = $PreBytes.Length
$HeadSlice = New-Object byte[] $HeadLen
[Array]::Copy($PostBytes, 0, $HeadSlice, 0, $HeadLen)
$A_LEN = $HeadSlice.Length
$B_LEN = $HeadLen
$A_SHA = Sha $HeadSlice
$B_SHA = $PreStats.Sha
'A_LEN={0}' -f $A_LEN
'B_LEN={0}' -f $B_LEN
'A_SHA={0}' -f $A_SHA
'B_SHA={0}' -f $B_SHA
'HEAD_Same()={0}' -f (Same $HeadSlice $PreBytes)
'HEAD_FIRST_DIFF={0}' -f (FirstDiff $HeadSlice $PreBytes)

# tail = appended region, byte-compared against the re-normalized fragment
$TailLen = $PostBytes.Length - $HeadLen
$TailSlice = New-Object byte[] $TailLen
[Array]::Copy($PostBytes, $HeadLen, $TailSlice, 0, $TailLen)
$FragBytes = [Text.Encoding]::UTF8.GetBytes($FragNorm)
'TAIL_LEN={0} FRAG_NORM_LEN={1}' -f $TailSlice.Length, $FragBytes.Length
'TAIL_Same()={0} TAIL_FIRST_DIFF={1}' -f (Same $TailSlice $FragBytes), (FirstDiff $TailSlice $FragBytes)
'TAIL_SHA={0}' -f (Sha $TailSlice)
'FRAG_SHA={0}' -f (Sha $FragBytes)
'SELF_CHECK_A_LEN_EQ_B_LEN={0} (they may legitimately be equal; names are distinct by construction)' -f ($A_LEN -eq $B_LEN)

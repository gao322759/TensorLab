# verify_k88_append.ps1  (ASCII only; R23 compliant -- no CJK anywhere)
# Re-issues the R22/R24 four outputs for the K88 append with DISTINCT names (no self-comparison).
#  - head  : first PRE_LEN bytes of the current file, sha recomputed NOW  vs  the PRE sha recorded at write time
#  - tail  : the appended region, compared BYTE BY BYTE against the fragment re-normalized the same way
$ErrorActionPreference = 'Stop'
$root = Split-Path (Split-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) -Parent) -Parent
$GapsPath = Join-Path $root 'docs\gaps.md'
$FragPath = Join-Path $PSScriptRoot '_k88.md'

$PRE_LEN_RECORDED = 259257
$PRE_SHA_RECORDED = 'D3DB5E6C611597D216401101F55493E3306ACE2B81E00EF708BBBF57896F0CD6'
$APPENDED_RECORDED = 6056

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

$PostBytes = [IO.File]::ReadAllBytes($GapsPath)
'POST_FILE_BYTES={0}' -f $PostBytes.Length

# --- head: bytes [0, PRE_LEN_RECORDED) ---
$HeadSlice = New-Object byte[] $PRE_LEN_RECORDED
[Array]::Copy($PostBytes, 0, $HeadSlice, 0, $PRE_LEN_RECORDED)
$A_LEN = $HeadSlice.Length
$B_LEN = $PRE_LEN_RECORDED
$A_SHA = Sha $HeadSlice
$B_SHA = $PRE_SHA_RECORDED
'A_LEN={0}' -f $A_LEN
'B_LEN={0}' -f $B_LEN
'A_SHA={0}' -f $A_SHA
'B_SHA={0}' -f $B_SHA
'HEAD_SHA_EQUAL={0}' -f ($A_SHA -eq $B_SHA)
'HEAD_LEN_EQUAL={0}' -f ($A_LEN -eq $B_LEN)

# --- tail: bytes [PRE_LEN_RECORDED, end) vs fragment re-normalized to CRLF ---
$TailLen = $PostBytes.Length - $PRE_LEN_RECORDED
$TailSlice = New-Object byte[] $TailLen
[Array]::Copy($PostBytes, $PRE_LEN_RECORDED, $TailSlice, 0, $TailLen)
$FragText = [IO.File]::ReadAllText($FragPath, [Text.Encoding]::UTF8)
$FragNorm = ($FragText -replace "`r`n", "`n") -replace "`r", "`n"
$FragNorm = $FragNorm -replace "`n", "`r`n"
$FragBytes = [Text.Encoding]::UTF8.GetBytes($FragNorm)
'TAIL_LEN={0}' -f $TailSlice.Length
'FRAG_NORM_LEN={0}' -f $FragBytes.Length
'APPENDED_RECORDED={0}' -f $APPENDED_RECORDED
'TAIL_Same()={0}' -f (Same $TailSlice $FragBytes)
'TAIL_FIRST_DIFF={0}' -f (FirstDiff $TailSlice $FragBytes)
'TAIL_SHA={0}' -f (Sha $TailSlice)
'FRAG_SHA={0}' -f (Sha $FragBytes)

# --- structural: head + tail recomposes the whole file byte-exactly ---
$Recomp = New-Object byte[] $PostBytes.Length
[Array]::Copy($HeadSlice, 0, $Recomp, 0, $HeadSlice.Length)
[Array]::Copy($TailSlice, 0, $Recomp, $HeadSlice.Length, $TailSlice.Length)
'RECOMPOSE_Same()={0}' -f (Same $Recomp $PostBytes)
'RECOMPOSE_FIRST_DIFF={0}' -f (FirstDiff $Recomp $PostBytes)
'RECOMPOSE_SHA={0}' -f (Sha $Recomp)

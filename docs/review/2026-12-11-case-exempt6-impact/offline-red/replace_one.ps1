# replace_one.ps1  (ASCII only; R23 compliant)
# -Target <abs> -OldFile <abs utf8> -NewFile <abs utf8>
# Replaces exactly one occurrence of the old text (asserts count==1). New text newlines are
# normalized to the target's separator so BARE_LF stays 0 on CRLF files.
# Reports R22/R24 region proof: prefix before + suffix after are byte-compared with PRE bytes
# held in memory from this run (distinct sources, no self-comparison).
param(
  [Parameter(Mandatory = $true)][string]$Target,
  [Parameter(Mandatory = $true)][string]$OldFile,
  [Parameter(Mandatory = $true)][string]$NewFile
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

$OldText = [IO.File]::ReadAllText($OldFile, [Text.Encoding]::UTF8)
$OldText = ($OldText -replace "`r`n", "`n") -replace "`r", "`n"
$OldText = $OldText.TrimEnd("`n")
$NewText = [IO.File]::ReadAllText($NewFile, [Text.Encoding]::UTF8)
$NewText = ($NewText -replace "`r`n", "`n") -replace "`r", "`n"
$NewText = $NewText.TrimEnd("`n")
if ($Sep -eq "`r`n") { $NewText = $NewText -replace "`n", "`r`n" }

$Count = 0; $Pos = 0; $SearchFrom = 0
while ($true) {
  $i = $PreText.IndexOf($OldText, $SearchFrom, [StringComparison]::Ordinal)
  if ($i -lt 0) { break }
  $Count++; $Pos = $i; $SearchFrom = $i + 1
}
'EXPECT_MATCHES=1 ACTUAL_MATCHES={0}' -f $Count
if ($Count -ne 1) { throw 'OLD_TEXT_COUNT_MISMATCH: old text must occur exactly once' }

$PrefixLen = [Text.Encoding]::UTF8.GetByteCount($PreText.Substring(0, $Pos))
$OldLen = [Text.Encoding]::UTF8.GetByteCount($OldText)
'REPLACE_AT_CHAR={0} PREFIX_BYTES={1} OLD_BYTES={2}' -f $Pos, $PrefixLen, $OldLen

$PostText = $PreText.Substring(0, $Pos) + $NewText + $PreText.Substring($Pos + $OldText.Length)
[IO.File]::WriteAllBytes($Target, [Text.Encoding]::UTF8.GetBytes($PostText))

$PostBytes = [IO.File]::ReadAllBytes($Target)
'POST_BYTES={0}' -f $PostBytes.Length
'POST_SHA={0}' -f (Sha $PostBytes)
'DELTA_BYTES={0}' -f ($PostBytes.Length - $PreBytes.Length)

# region 1: untouched prefix  (A = post disk bytes, B = pre disk bytes retained in memory)
$A_Prefix = Slice $PostBytes 0 $PrefixLen
$B_Prefix = Slice $PreBytes 0 $PrefixLen
'A_LEN={0}' -f $A_Prefix.Length
'B_LEN={0}' -f $B_Prefix.Length
'A_SHA={0}' -f (Sha $A_Prefix)
'B_SHA={0}' -f (Sha $B_Prefix)
'PREFIX_Same()={0}' -f (Same $A_Prefix $B_Prefix)
'PREFIX_FIRST_DIFF={0}' -f (FirstDiff $A_Prefix $B_Prefix)

# region 2: untouched suffix
$NewLen = [Text.Encoding]::UTF8.GetByteCount($NewText)
$PreSuffixLen = $PreBytes.Length - $PrefixLen - $OldLen
$A_Suf = Slice $PostBytes ($PrefixLen + $NewLen) $PreSuffixLen
$B_Suf = Slice $PreBytes ($PrefixLen + $OldLen) $PreSuffixLen
'SUFFIX_T_LEN={0}' -f $PreSuffixLen
'SUFFIX_Same()={0}' -f (Same $A_Suf $B_Suf)
'SUFFIX_FIRST_DIFF={0}' -f (FirstDiff $A_Suf $B_Suf)

# region 3: the replaced region equals the normalized new text
$A_New = Slice $PostBytes $PrefixLen $NewLen
$B_New = [Text.Encoding]::UTF8.GetBytes($NewText)
'(NEW_Same()={0}) (NEW_FIRST_DIFF={1})' -f (Same $A_New $B_New), (FirstDiff $A_New $B_New)

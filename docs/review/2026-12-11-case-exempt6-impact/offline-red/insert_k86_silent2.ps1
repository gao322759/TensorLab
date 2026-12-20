# insert_k86_silent2.ps1  (ASCII ONLY -- no CJK anywhere; PS 5.1 reads BOM-less .ps1 as CP936, pit 100)
# Inserts the K86 "silent wrong value" supplement before the blank line that precedes "### K87".
# Anchor is ASCII: the level-3 heading "### K87" (assert EXPECT_MATCHES==1).
# Reversibility: prefix + suffix must reproduce the PRE bytes exactly (R22 independent recompute).
$ErrorActionPreference = 'Stop'
$root = Split-Path (Split-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) -Parent) -Parent
$gaps = Join-Path $root 'docs\gaps.md'
$frag = Join-Path $PSScriptRoot '_k86-silent.md'

function Sha([byte[]]$b) {
  return ((([Security.Cryptography.SHA256]::Create().ComputeHash($b)) | ForEach-Object { $_.ToString('X2') }) -join '')
}
function Seven([byte[]]$b, [string]$tag) {
  $h = Sha $b
  $lf = 0; $cr = 0; $bare = 0
  for ($i = 0; $i -lt $b.Length; $i++) {
    if ($b[$i] -eq 0x0A) { $lf++; if ($i -eq 0 -or $b[$i - 1] -ne 0x0D) { $bare++ } }
    elseif ($b[$i] -eq 0x0D) { $cr++ }
  }
  $bom = ($b.Length -ge 3 -and $b[0] -eq 0xEF)
  Write-Host ('{0}: BYTES={1} LF={2} CR={3} BARE_LF={4} LONE_CR={5} BOM={6} CRLF={7} SHA={8}' -f $tag, $b.Length, $lf, $cr, $bare, ($cr - ($lf - $bare)), $bom, ($lf - $bare), $h)
  return $h
}
function FirstDiff([byte[]]$a, [byte[]]$b) {
  $n = [Math]::Min($a.Length, $b.Length)
  for ($i = 0; $i -lt $n; $i++) { if ($a[$i] -ne $b[$i]) { return $i } }
  if ($a.Length -ne $b.Length) { return $n }
  return -1
}

$pre = [IO.File]::ReadAllBytes($gaps)
$preSha = Seven $pre 'PRE'

$text = [IO.File]::ReadAllText($gaps, [Text.Encoding]::UTF8)
if ($text -match "`r`n") { $sep = "`r`n" } else { $sep = "`n" }
$eolTag = 'CRLF'; if ($sep -eq "`n") { $eolTag = 'LF' }
'EOL_USED={0}' -f $eolTag
$lines = $text -split [regex]::Escape($sep)
'TOTAL_LINES={0}' -f $lines.Length

$hits = @()
for ($i = 0; $i -lt $lines.Length; $i++) { if ($lines[$i] -match '^### K87') { $hits += $i } }
'EXPECT_MATCHES=1 ACTUAL_MATCHES={0}' -f $hits.Count
if ($hits.Count -ne 1) { throw 'ANCHOR_MISMATCH: expected exactly 1 K87 heading' }
$iK87 = $hits[0]
'ANCHOR_LINE_K87={0} (1-based {1})' -f $iK87, ($iK87 + 1)

$ins = $iK87
if ($lines[$iK87 - 1] -eq '') { $ins = $iK87 - 1 }
'INSERT_AT_INDEX={0} (1-based {1})' -f $ins, ($ins + 1)
if (-not $lines[$ins - 1].StartsWith('- **')) { throw 'ANCHOR_MISMATCH: previous non-blank line is not a bullet' }
'PREV_BULLET_HEAD=' + $lines[$ins - 1].Substring(0, [Math]::Min(24, $lines[$ins - 1].Length))

$prefix = @(); if ($ins -gt 0) { $prefix = $lines[0..($ins - 1)] }
$suffix = @(); if ($ins -le $lines.Length - 1) { $suffix = $lines[$ins..($lines.Length - 1)] }
'PREFIX_LINES={0} SUFFIX_LINES={1}' -f $prefix.Length, $suffix.Length

$backBytes = [Text.Encoding]::UTF8.GetBytes(((@($prefix) + @($suffix)) -join $sep))
$rd = FirstDiff $backBytes $pre
$revSame = ($rd -eq -1 -and $backBytes.Length -eq $pre.Length)
'REVERSE_EXACT={0} REVERSE_FIRST_DIFF={1} BACK_LEN={2} PRE_LEN={3}' -f $revSame, $rd, $backBytes.Length, $pre.Length
if (-not $revSame) { throw 'REVERSE_PROOF_FAILED, not writing' }

$fragText = [IO.File]::ReadAllText($frag, [Text.Encoding]::UTF8)
$fragNorm = ($fragText -replace "`r`n", "`n") -replace "`n", $sep
$newLines = $fragNorm -split [regex]::Escape($sep)
while ($newLines.Length -gt 0 -and $newLines[$newLines.Length - 1] -eq '') { $newLines = $newLines[0..($newLines.Length - 2)] }
'INSERT_LINES={0}' -f $newLines.Length

$all = @($prefix) + @($newLines) + @($suffix)
$newText = $all -join $sep
[IO.File]::WriteAllBytes($gaps, [Text.Encoding]::UTF8.GetBytes($newText))

$post = [IO.File]::ReadAllBytes($gaps)
$postSha = Seven $post 'POST'
'DELTA_BYTES={0}' -f ($post.Length - $pre.Length)

$headText = (@($prefix) -join $sep) + $sep
$headBytes = [Text.Encoding]::UTF8.GetBytes($headText)
$headSlice = New-Object byte[] $headBytes.Length
[Array]::Copy($post, 0, $headSlice, 0, $headBytes.Length)
$A_SHA = Sha $headBytes
$B_SHA = Sha $headSlice
$fd = FirstDiff $headBytes $headSlice
'Same()={0} A_LEN={1} B_LEN={2} FIRST_DIFF={3}' -f ($A_SHA -eq $B_SHA -and $headBytes.Length -eq $headSlice.Length -and $fd -eq -1), $headBytes.Length, $headSlice.Length, $fd
'A_SHA={0}' -f $A_SHA
'B_SHA={0}' -f $B_SHA

$tailBytes = [Text.Encoding]::UTF8.GetBytes((@($suffix) -join $sep))
$tailLen = $tailBytes.Length
$tailSlice = New-Object byte[] $tailLen
[Array]::Copy($post, ($post.Length - $tailLen), $tailSlice, 0, $tailLen)
$tfd = FirstDiff $tailBytes $tailSlice
'TAIL_Same()={0} T_LEN={1} TAIL_FIRST_DIFF={2}' -f ((Sha $tailBytes) -eq (Sha $tailSlice) -and $tailLen -eq $tailSlice.Length -and $tfd -eq -1), $tailLen, $tfd

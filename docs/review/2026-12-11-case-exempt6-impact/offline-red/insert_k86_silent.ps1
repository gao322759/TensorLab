# insert_k86_silent.ps1  (ASCII only: PS 5.1 + GBK console)
# Inserts the K86 "silent wrong value" supplement right after the K86 last bullet.
# Anchor (R8-a: whole line, assert EXPECT_MATCHES==1): the "另立单提示（2026-12-11T05:45" bullet.
# Reversibility: prefix + anchor + suffix must reproduce the PRE bytes exactly (R22: independent recompute).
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
$lines = $text -split [regex]::Escape($sep)
'EOL_USED={0} TOTAL_LINES={1}' -f ($sep -replace "`r", 'CR' -replace "`n", 'LF'), $lines.Length

$pat = '^- \*\*另立单提示（2026-12-11T05:45'
$hits = @()
for ($i = 0; $i -lt $lines.Length; $i++) { if ($lines[$i] -match $pat) { $hits += $i } }
'EXPECT_MATCHES=1 ACTUAL_MATCHES={0}' -f $hits.Count
if ($hits.Count -ne 1) { throw 'ANCHOR_MISMATCH: expected exactly 1 anchor line' }
$idx = $hits[0]
'ANCHOR_LINE={0} (1-based {1})' -f $idx, ($idx + 1)
'ANCHOR_HEAD=' + $lines[$idx].Substring(0, [Math]::Min(40, $lines[$idx].Length))

$prefix = @(); if ($idx -gt 0) { $prefix = $lines[0..($idx - 1)] }
$suffix = @(); if ($idx -lt $lines.Length - 1) { $suffix = $lines[($idx + 1)..($lines.Length - 1)] }

# reversibility proof BEFORE writing
$backBytes = [Text.Encoding]::UTF8.GetBytes(((@($prefix) + @($lines[$idx]) + @($suffix)) -join $sep))
$rd = FirstDiff $backBytes $pre
$revSame = ($rd -eq -1 -and $backBytes.Length -eq $pre.Length)
'REVERSE_EXACT={0} REVERSE_FIRST_DIFF={1} BACK_LEN={2} PRE_LEN={3}' -f $revSame, $rd, $backBytes.Length, $pre.Length
if (-not $revSame) { throw 'REVERSE_PROOF_FAILED, not writing' }

# frag -> CRLF-normalized lines
$fragText = [IO.File]::ReadAllText($frag, [Text.Encoding]::UTF8)
$fragNorm = ($fragText -replace "`r`n", "`n") -replace "`n", $sep
$newLines = $fragNorm -split [regex]::Escape($sep)
while ($newLines.Length -gt 0 -and $newLines[$newLines.Length - 1] -eq '') { $newLines = $newLines[0..($newLines.Length - 2)] }
'INSERT_LINES={0}' -f $newLines.Length

$all = @($prefix) + @($lines[$idx]) + @($newLines) + @($suffix)
$newText = $all -join $sep
[IO.File]::WriteAllBytes($gaps, [Text.Encoding]::UTF8.GetBytes($newText))

$post = [IO.File]::ReadAllBytes($gaps)
$postSha = Seven $post 'POST'
'DELTA_BYTES={0}' -f ($post.Length - $pre.Length)

# R22: validate the untouched head by INDEPENDENT recompute (not by delta arithmetic)
$headText = ((@($prefix) + @($lines[$idx])) -join $sep) + $sep
$headBytes = [Text.Encoding]::UTF8.GetBytes($headText)
$headSlice = New-Object byte[] $headBytes.Length
[Array]::Copy($post, 0, $headSlice, 0, $headBytes.Length)
$A_SHA = Sha $headBytes
$B_SHA = Sha $headSlice
$fd = FirstDiff $headBytes $headSlice
'Same()={0} A_LEN={1} B_LEN={2} FIRST_DIFF={3}' -f ($A_SHA -eq $B_SHA -and $headBytes.Length -eq $headSlice.Length -and $fd -eq -1), $headBytes.Length, $headSlice.Length, $fd
'A_SHA={0}' -f $A_SHA
'B_SHA={0}' -f $B_SHA
# and the tail must equal suffix bytes exactly
$tailBytes = [Text.Encoding]::UTF8.GetBytes(($sep + (@($suffix) -join $sep)))
$tailLen = $tailBytes.Length
$tailSlice = New-Object byte[] $tailLen
[Array]::Copy($post, ($post.Length - $tailLen), $tailSlice, 0, $tailLen)
$tfd = FirstDiff $tailBytes $tailSlice
'TAIL_Same()={0} T_LEN={1} TAIL_FIRST_DIFF={2}' -f ((Sha $tailBytes) -eq (Sha $tailSlice) -and $tfd -eq -1), $tailLen, $tfd

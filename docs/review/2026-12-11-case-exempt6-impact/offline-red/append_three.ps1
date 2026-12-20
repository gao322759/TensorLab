# append_three.ps1  (ASCII only)
# (a) gaps.md        <- K86 v2        (CRLF, tracked, append at end)
# (b) META-RULES.md  <- R22 append    (CRLF)
# (c) kernel-notes.md<- pits 100/101  (EOL auto-detected from file)
# Every check prints A_LEN/B_LEN + SAME + FIRST_DIFF + head-sha identity (R22 form, 4 outputs).
$ErrorActionPreference = 'Stop'
$root = Split-Path (Split-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) -Parent) -Parent

function Sha([byte[]]$b) { return ([Security.Cryptography.SHA256]::Create().ComputeHash($b) | ForEach-Object { $_.ToString('X2') }) -join '' }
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
  $lf = 0; $cr = 0; $bare = 0
  for ($i = 0; $i -lt $b.Length; $i++) {
    if ($b[$i] -eq 0x0A) { $lf++; if ($i -eq 0 -or $b[$i - 1] -ne 0x0D) { $bare++ } }
    elseif ($b[$i] -eq 0x0D) { $cr++ }
  }
  return @{ Lf = $lf; Cr = $cr; Bare = $bare; Bom = ($b.Length -ge 3 -and $b[0] -eq 0xEF); Sha = (Sha $b) }
}

function DoAppend([string]$target, [string]$fragPath, [string]$eol) {
  $pre = [IO.File]::ReadAllBytes($target)
  $s0 = Stats $pre
  Write-Host ('PRE  {0}: BYTES={1} LF={2} CR={3} BARE={4} BOM={5} SHA={6}' -f (Split-Path $target -Leaf), $pre.Length, $s0.Lf, $s0.Cr, $s0.Bare, $s0.Bom, $s0.Sha)
  $text = [IO.File]::ReadAllText($fragPath, [Text.Encoding]::UTF8)
  $norm = ($text -replace "`r`n", "`n") -replace "`r", "`n"
  if ($eol -eq 'CRLF') { $norm = $norm -replace "`n", "`r`n" }
  $add = [Text.Encoding]::UTF8.GetBytes($norm)
  $out = New-Object byte[] ($pre.Length + $add.Length)
  [Array]::Copy($pre, 0, $out, 0, $pre.Length)
  [Array]::Copy($add, 0, $out, $pre.Length, $add.Length)
  [IO.File]::WriteAllBytes($target, $out)
  $post = [IO.File]::ReadAllBytes($target)
  $s1 = Stats $post
  Write-Host ('POST {0}: BYTES={1} LF={2} CR={3} BARE={4} BOM={5} SHA={6}' -f (Split-Path $target -Leaf), $post.Length, $s1.Lf, $s1.Cr, $s1.Bare, $s1.Bom, $s1.Sha)
  $head = New-Object byte[] $pre.Length
  [Array]::Copy($post, 0, $head, 0, $pre.Length)
  Write-Host ('A_LEN={0} B_LEN={1} APPENDED={2}' -f $head.Length, $pre.Length, $add.Length)
  Write-Host ('SAME={0}' -f (Same $head $pre))
  Write-Host ('FIRST_DIFF={0}' -f (FirstDiff $head $pre))
  Write-Host ('A_SHA={0}' -f (Sha $head))
  Write-Host ('B_SHA={0}' -f $s0.Sha)
}

DoAppend (Join-Path $root 'docs\gaps.md')                                             (Join-Path $PSScriptRoot '_k86-v2.md')          'CRLF'
Write-Host '---'
DoAppend (Join-Path $root 'docs\review\2026-12-09-final-regate\META-RULES.md')       (Join-Path $PSScriptRoot '_meta-r22-append.md') 'CRLF'
Write-Host '---'
$kn = Join-Path $root 'docs\kernel-notes.md'
$kb = [IO.File]::ReadAllBytes($kn)
$s = Stats $kb
$eol = 'LF'
if ($s.Cr -gt 0 -and ($s.Lf - $s.Bare) -gt 0) { $eol = 'CRLF' }
Write-Host ('KERNEL-NOTES PRE: BYTES={0} LF={1} CR={2} BARE={3} BOM={4} SHA={5} EOL={6}' -f $kb.Length, $s.Lf, $s.Cr, $s.Bare, $s.Bom, $s.Sha, $eol)
DoAppend $kn (Join-Path $PSScriptRoot '_pits-100-101.md') $eol

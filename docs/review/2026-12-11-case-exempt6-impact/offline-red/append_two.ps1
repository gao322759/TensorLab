# append_two.ps1  (ASCII only)
# Appends (a) REPORT.md §11.8-11.10 (LF) and (b) META-RULES.md R22 (CRLF).
# Every check is an independent byte-for-byte recompute (R22), never a delta/derived count.
$ErrorActionPreference = 'Stop'
$root = Split-Path (Split-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) -Parent) -Parent

function Sha([byte[]]$b) { return ([Security.Cryptography.SHA256]::Create().ComputeHash($b) | ForEach-Object { $_.ToString('X2') }) -join '' }
function Report([byte[]]$b, [string]$tag) {
  $lf = 0; $cr = 0; $bare = 0
  for ($i = 0; $i -lt $b.Length; $i++) {
    if ($b[$i] -eq 0x0A) { $lf++; if ($i -eq 0 -or $b[$i - 1] -ne 0x0D) { $bare++ } }
    elseif ($b[$i] -eq 0x0D) { $cr++ }
  }
  $h = Sha $b
  Write-Host ('{0}: BYTES={1} SHA256={2} LF={3} CR={4} BARE_LF={5} BOM={6} PREFIX8={7} SUFFIX8={8}' -f $tag, $b.Length, $h, $lf, $cr, $bare, ($b.Length -ge 3 -and $b[0] -eq 0xEF), $h.Substring(0, 8), $h.Substring(56))
}
function Same([byte[]]$a, [byte[]]$b) {
  if ($a.Length -ne $b.Length) { return $false }
  for ($i = 0; $i -lt $a.Length; $i++) { if ($a[$i] -ne $b[$i]) { return $false } }
  return $true
}
function Append([string]$target, [string]$fragPath, [string]$eol) {
  $pre = [IO.File]::ReadAllBytes($target)
  Report $pre ($eol + ' PRE')
  $text = [IO.File]::ReadAllText($fragPath, [Text.Encoding]::UTF8)
  $norm = ($text -replace "`r`n", "`n") -replace "`r", "`n"
  if ($eol -eq 'CRLF') { $norm = $norm -replace "`n", "`r`n" }
  $add = [Text.Encoding]::UTF8.GetBytes($norm)
  $out = New-Object byte[] ($pre.Length + $add.Length)
  [Array]::Copy($pre, 0, $out, 0, $pre.Length)
  [Array]::Copy($add, 0, $out, $pre.Length, $add.Length)
  [IO.File]::WriteAllBytes($target, $out)
  $post = [IO.File]::ReadAllBytes($target)
  Report $post ($eol + ' POST')
  $head = New-Object byte[] $pre.Length
  [Array]::Copy($post, 0, $head, 0, $pre.Length)
  Write-Host ('EQUALS_PRE={0}' -f (Same $head $pre))
  Write-Host ('HEAD_SHA_MATCHES_PRE={0}' -f ((Sha $head) -eq (Sha $pre)))
}

Append (Join-Path $root 'docs\review\2026-12-11-matlabfalse-census\REPORT.md') (Join-Path $PSScriptRoot '_report-s118.md') 'LF'
Write-Host '---'
Append (Join-Path $root 'docs\review\2026-12-09-final-regate\META-RULES.md') (Join-Path $PSScriptRoot '_meta-r22.md') 'CRLF'

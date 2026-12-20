# append_one.ps1  (ASCII only)  -Target <abs path> -Frag <abs path> [-Eol CRLF|LF|AUTO]
# Appends one CRLF/LF-normalized fragment and prints the R22 four-output form.
param(
  [Parameter(Mandatory = $true)][string]$Target,
  [Parameter(Mandatory = $true)][string]$Frag,
  [string]$Eol = 'AUTO'
)
$ErrorActionPreference = 'Stop'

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

$pre = [IO.File]::ReadAllBytes($Target)
$s0 = Stats $pre
$use = $Eol
if ($use -eq 'AUTO') {
  $use = 'LF'
  if ($s0.Cr -gt 0 -and ($s0.Lf - $s0.Bare) -gt 0) { $use = 'CRLF' }
}
Write-Host ('PRE  {0}: BYTES={1} LF={2} CR={3} BARE={4} BOM={5} EOL={6} SHA={7}' -f (Split-Path $Target -Leaf), $pre.Length, $s0.Lf, $s0.Cr, $s0.Bare, $s0.Bom, $use, $s0.Sha)

$text = [IO.File]::ReadAllText($Frag, [Text.Encoding]::UTF8)
$norm = ($text -replace "`r`n", "`n") -replace "`r", "`n"
if ($use -eq 'CRLF') { $norm = $norm -replace "`n", "`r`n" }
$add = [Text.Encoding]::UTF8.GetBytes($norm)
$out = New-Object byte[] ($pre.Length + $add.Length)
[Array]::Copy($pre, 0, $out, 0, $pre.Length)
[Array]::Copy($add, 0, $out, $pre.Length, $add.Length)
[IO.File]::WriteAllBytes($Target, $out)

$post = [IO.File]::ReadAllBytes($Target)
$s1 = Stats $post
Write-Host ('POST {0}: BYTES={1} LF={2} CR={3} BARE={4} BOM={5} SHA={6}' -f (Split-Path $Target -Leaf), $post.Length, $s1.Lf, $s1.Cr, $s1.Bare, $s1.Bom, $s1.Sha)
$head = New-Object byte[] $pre.Length
[Array]::Copy($post, 0, $head, 0, $pre.Length)
Write-Host ('A_LEN={0} B_LEN={1} APPENDED={2}' -f $head.Length, $pre.Length, $add.Length)
Write-Host ('SAME={0}' -f (Same $head $pre))
Write-Host ('FIRST_DIFF={0}' -f (FirstDiff $head $pre))
Write-Host ('A_SHA={0}' -f (Sha $head))
Write-Host ('B_SHA={0}' -f $s0.Sha)

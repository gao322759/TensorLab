# append_report_s11.ps1  (ASCII only; REPORT.md is LF-only, so force LF)
$ErrorActionPreference = 'Stop'
$root = Split-Path (Split-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) -Parent) -Parent
$rep = Join-Path $root 'docs\review\2026-12-11-matlabfalse-census\REPORT.md'
$frag = Join-Path $PSScriptRoot '_report-s11.md'
$snap = Join-Path $PSScriptRoot '_report.PRE11'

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

$pre = [IO.File]::ReadAllBytes($rep)
Report $pre 'PRE'
[IO.File]::WriteAllBytes($snap, $pre)

$text = [IO.File]::ReadAllText($frag, [Text.Encoding]::UTF8)
$norm = ($text -replace "`r`n", "`n") -replace "`r", "`n"
$add = [Text.Encoding]::UTF8.GetBytes($norm)
$out = New-Object byte[] ($pre.Length + $add.Length)
[Array]::Copy($pre, 0, $out, 0, $pre.Length)
[Array]::Copy($add, 0, $out, $pre.Length, $add.Length)
[IO.File]::WriteAllBytes($rep, $out)

$post = [IO.File]::ReadAllBytes($rep)
Report $post 'POST'
'DELTA_BYTES={0} appended={1}' -f ($post.Length - $pre.Length), $add.Length
$trim = New-Object byte[] ($post.Length - $add.Length)
[Array]::Copy($post, 0, $trim, 0, $trim.Length)
'EQUALS_PRE={0}' -f (Same $trim $pre)
